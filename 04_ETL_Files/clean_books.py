from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text

DATA = Path(__file__).resolve().parent.parent / "09_Source_Data"
engine = create_engine("mysql+pymysql://root:@localhost/library_dw")

# Every spelling found in the sources -> one standard name
DEPARTMENTS = {
    "Computer Science": ["CS", "Computer Science", "CompSci", "Comp Sci"],
    "Engineering": ["ENG", "Engineering", "Engr"],
    "Business": ["BUS", "Business", "Biz Admin", "Biz"],
    "Health Sciences": ["HLTH", "Health Sciences", "Health Sci", "HS"],
    "Education": ["EDU", "Education", "Educ"],
    "Agriculture": ["AGR", "Agriculture", "Agric"],
    "Law": ["LAW", "Law", "Legal Studies", "Legal"],
}
DEPT_MAP = {v.lower(): name for name, variants in DEPARTMENTS.items() for v in variants}


def parse_date(column):
    # Two formats in this source: DD/MM/YYYY (old rows) and YYYY-MM-DD
    old = pd.to_datetime(column, format="%d/%m/%Y", errors="coerce")
    new = pd.to_datetime(column, format="%Y-%m-%d", errors="coerce")
    return old.fillna(new)


def date_key(column):
    return pd.to_numeric(column.dt.strftime("%Y%m%d")).astype("Int64")


def build_dates():
    d = pd.Series(pd.date_range("2024-01-01", "2024-12-31"))
    return pd.DataFrame({
        "date_key": date_key(d),
        "full_date": d.dt.date,
        "year_number": d.dt.year,
        "quarter_number": d.dt.quarter,
        "month_number": d.dt.month,
        "month_name": d.dt.month_name(),
        "week_of_year": d.dt.strftime("%W").astype(int),
        "day_of_month": d.dt.day,
        "day_name": d.dt.day_name(),
        "is_weekend": (d.dt.dayofweek >= 5).astype(int),
    })


def transform(raw, students, books):
    log = []

    def record(rows, error_type, message):
        for tid in rows["TransactionID"]:
            log.append({"source_table": "stg_book_transactions", "record_id": str(tid),
                        "error_type": error_type, "error_message": message})

    df = raw.sort_values("TransactionID", key=pd.to_numeric).copy()

    # Rule 1: exact duplicates (same TransactionID)
    dup = df.duplicated("TransactionID")
    record(df[dup], "EXACT_DUPLICATE", "Repeated TransactionID removed")
    df = df[~dup].copy()

    # Rule 2: one date type
    df["checkout"] = parse_date(df["CheckoutDate"])
    df["returned"] = parse_date(df["ReturnDate"])

    # Rule 3: logical duplicates (same student, book and day)
    dup = df.duplicated(["StudentID", "BookISBN", "checkout"])
    record(df[dup], "LOGICAL_DUPLICATE", "Same student, book and date removed")
    df = df[~dup].copy()

    # Rule 4: standard department names; fill missing ones from student master
    df["department"] = df["Department"].str.strip().str.lower().map(DEPT_MAP)
    missing = df["department"].isna()
    record(df[missing], "MISSING_DEPARTMENT", "Filled from student master")
    lookup = students.set_index("StudentID")["Department"]
    df.loc[missing, "department"] = df.loc[missing, "StudentID"].map(lookup)

    # Rule 5: reject invalid rows
    bad = (df["checkout"].isna()
           | df["department"].isna()
           | ~df["StudentID"].isin(students["StudentID"])
           | ~df["BookISBN"].isin(books["BookISBN"])
           | (df["ReturnDate"].notna() & df["returned"].isna())
           | (df["returned"] < df["checkout"]))
    record(df[bad], "REJECTED", "Invalid date, department, student or book")
    df = df[~bad].copy()

    # Rule 6: missing ReturnDate means the book is not returned
    df["return_status"] = df["returned"].notna().map({True: "Returned", False: "Not Returned"})
    df["loan_duration_days"] = (df["returned"] - df["checkout"]).dt.days.astype("Int64")

    return df, pd.DataFrame(log)


def keys(conn, table, name_column, key_column):
    data = pd.read_sql(f"SELECT {name_column}, {key_column} FROM {table}", conn)
    return data.set_index(name_column)[key_column]


def main():
    students = pd.read_csv(DATA / "student_master.csv", dtype=str)
    books = pd.read_csv(DATA / "book_catalog.csv", dtype=str)

    with engine.begin() as conn:
        raw = pd.read_sql("SELECT * FROM stg_book_transactions", conn)
        df, log = transform(raw, students, books)

        # Full load: empty facts first, then dimensions
        for table in ["fact_book_loans", "fact_digital_downloads", "fact_room_bookings",
                      "dim_date", "dim_department", "dim_student", "dim_book"]:
            conn.execute(text(f"DELETE FROM {table}"))
        conn.execute(text("DELETE FROM etl_error_log WHERE source_table = 'stg_book_transactions'"))

        def load(data, table):
            data.to_sql(table, conn, if_exists="append", index=False)
            print(f"{table}: {len(data)} rows loaded")

        load(build_dates(), "dim_date")
        load(pd.DataFrame({"department_name": list(DEPARTMENTS) + ["Unknown"]}), "dim_department")

        dim_student = students.rename(columns={"StudentID": "student_id", "Level": "student_level"})
        unknown = pd.DataFrame([{"student_id": "Unknown", "student_level": "Unknown"}])
        load(pd.concat([dim_student[["student_id", "student_level"]], unknown]), "dim_student")

        load(books.rename(columns={"BookISBN": "isbn", "Title": "title",
                                   "BookCategory": "book_category"}), "dim_book")

        fact = pd.DataFrame({
            "transaction_id": df["TransactionID"].astype(int),
            "checkout_date_key": date_key(df["checkout"]),
            "return_date_key": date_key(df["returned"]),
            "student_key": df["StudentID"].map(keys(conn, "dim_student", "student_id", "student_key")),
            "department_key": df["department"].map(keys(conn, "dim_department", "department_name", "department_key")),
            "book_key": df["BookISBN"].map(keys(conn, "dim_book", "isbn", "book_key")),
            "loan_duration_days": df["loan_duration_days"],
            "return_status": df["return_status"],
        })
        load(fact, "fact_book_loans")
        load(log, "etl_error_log")


if __name__ == "__main__":
    main()
