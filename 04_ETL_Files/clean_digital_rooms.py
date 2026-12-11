import pandas as pd
from sqlalchemy import text
from clean_books import DATA, DEPT_MAP, engine, date_key, keys

# Each Excel sheet has its own date format, so parse by sheet (never guess)
SHEET_FORMATS = {"Jan-Jun 2024": "%m/%d/%Y",
                 "Jul-Sep 2024": "%Y-%d-%m",
                 "Oct-Dec 2024": "%b %d, %Y"}
RESOURCES = {"e-book": "E-book", "journal": "Journal", "article": "Article"}
SLOTS = {"morning": "Morning", "8am-10am": "Morning", "am": "Morning",
         "afternoon": "Afternoon", "1pm-3pm": "Afternoon", "pm": "Afternoon",
         "evening": "Evening", "6pm-8pm": "Evening", "eve": "Evening"}
SLOT_RANGES = {"Morning": "8AM-10AM", "Afternoon": "1PM-3PM", "Evening": "6PM-8PM"}


def entry(source, record_id, error_type, message):
    return {"source_table": source, "record_id": str(record_id),
            "error_type": error_type, "error_message": message}


def transform_digital(raw):
    source = "stg_digital_usage"
    df = raw.copy()
    df["date"] = pd.NaT
    for sheet, date_format in SHEET_FORMATS.items():
        rows = df["source_sheet"] == sheet
        df.loc[rows, "date"] = pd.to_datetime(df.loc[rows, "Date"], format=date_format, errors="coerce")
    df["date"] = pd.to_datetime(df["date"])

    df["department"] = df["Faculty"].str.strip().str.lower().map(DEPT_MAP)
    df["resource"] = df["ResourceType"].str.strip().str.lower().map(RESOURCES)
    df["downloads"] = pd.to_numeric(df["DownloadCount"].str.replace(",", ""), errors="coerce")
    df["minutes"] = pd.to_numeric(df["Duration_Minutes"], errors="coerce").astype("Int64")

    bad = (df[["date", "department", "resource", "downloads", "UserType"]].isna().any(axis=1)
           | (df["downloads"] < 0))
    log = [entry(source, r.Date, "REJECTED", "Invalid date, faculty, resource, user or count")
           for r in df[bad].itertuples()]
    df = df[~bad].copy()
    log.append(entry(source, "ALL", "MISSING_DURATION",
                     f"{df['minutes'].isna().sum()} rows kept with NULL Duration_Minutes"))
    return df, log


def transform_rooms(raw, students):
    source = "stg_room_bookings"
    log = []

    def record(rows, error_type, message):
        log.extend(entry(source, i, error_type, message) for i in rows["BookingID"])

    df = raw.sort_values("BookingID", key=pd.to_numeric).copy()

    dup = df.duplicated("BookingID")
    record(df[dup], "EXACT_DUPLICATE", "Repeated BookingID removed")
    df = df[~dup].copy()

    # R101, R-101 and Room101 all become R101
    df["room"] = "R" + df["RoomNumber"].str.extract(r"(\d+)")[0]
    iso = pd.to_datetime(df["BookingDate"], format="%Y-%m-%d", errors="coerce")
    short = pd.to_datetime(df["BookingDate"], format="%d-%b-%Y", errors="coerce")
    df["date"] = iso.fillna(short)
    df["slot"] = df["TimeSlot"].str.strip().str.lower().map(SLOTS)
    df["hours"] = pd.to_numeric(df["DurationHours"], errors="coerce")
    df["student"] = df["StudentID"].fillna("Unknown").replace("", "Unknown")

    dup = df.duplicated(["room", "date", "slot", "student", "hours", "Purpose"])
    record(df[dup], "LOGICAL_DUPLICATE", "Same booking under a new ID removed")
    df = df[~dup].copy()

    lookup = students.set_index("StudentID")["Department"]
    df["department"] = df["student"].map(lookup)
    df.loc[df["student"] == "Unknown", "department"] = "Unknown"

    bad = (df[["room", "date", "slot", "department", "Purpose"]].isna().any(axis=1)
           | ~df["hours"].between(0.5, 8))
    record(df[bad], "REJECTED", "Invalid room, date, slot, student, purpose or hours")
    df = df[~bad].copy()
    log.append(entry(source, "ALL", "MISSING_STUDENT",
                     f"{(df['student'] == 'Unknown').sum()} walk-ins linked to Unknown student"))
    return df, log


def main():
    students = pd.read_csv(DATA / "student_master.csv", dtype=str)

    with engine.begin() as conn:
        digital, digital_log = transform_digital(pd.read_sql("SELECT * FROM stg_digital_usage", conn))
        rooms, room_log = transform_rooms(pd.read_sql("SELECT * FROM stg_room_bookings", conn), students)

        for table in ["fact_digital_downloads", "fact_room_bookings", "dim_resource_type",
                      "dim_user_type", "dim_room", "dim_time_slot", "dim_purpose"]:
            conn.execute(text(f"DELETE FROM {table}"))
        conn.execute(text("DELETE FROM etl_error_log WHERE source_table IN "
                          "('stg_digital_usage', 'stg_room_bookings')"))

        def load(data, table):
            data.to_sql(table, conn, if_exists="append", index=False)
            print(f"{table}: {len(data)} rows loaded")

        def dimension(table, column, values):
            load(pd.DataFrame({column: sorted(values.unique())}), table)

        dimension("dim_resource_type", "resource_type_name", digital["resource"])
        dimension("dim_user_type", "user_type_name", digital["UserType"])
        dimension("dim_room", "room_number", rooms["room"])
        dimension("dim_purpose", "purpose_name", rooms["Purpose"])
        load(pd.DataFrame({"slot_name": list(SLOT_RANGES),
                           "time_range": list(SLOT_RANGES.values())}), "dim_time_slot")

        departments = keys(conn, "dim_department", "department_name", "department_key")

        load(pd.DataFrame({
            "date_key": date_key(digital["date"]),
            "department_key": digital["department"].map(departments),
            "resource_type_key": digital["resource"].map(
                keys(conn, "dim_resource_type", "resource_type_name", "resource_type_key")),
            "user_type_key": digital["UserType"].map(
                keys(conn, "dim_user_type", "user_type_name", "user_type_key")),
            "download_count": digital["downloads"].astype(int),
            "duration_minutes": digital["minutes"],
        }), "fact_digital_downloads")

        load(pd.DataFrame({
            "booking_id": rooms["BookingID"].astype(int),
            "date_key": date_key(rooms["date"]),
            "student_key": rooms["student"].map(keys(conn, "dim_student", "student_id", "student_key")),
            "department_key": rooms["department"].map(departments),
            "room_key": rooms["room"].map(keys(conn, "dim_room", "room_number", "room_key")),
            "time_slot_key": rooms["slot"].map(keys(conn, "dim_time_slot", "slot_name", "time_slot_key")),
            "purpose_key": rooms["Purpose"].map(keys(conn, "dim_purpose", "purpose_name", "purpose_key")),
            "duration_hours": rooms["hours"],
        }), "fact_room_bookings")

        load(pd.DataFrame(digital_log + room_log), "etl_error_log")


if __name__ == "__main__":
    main()
