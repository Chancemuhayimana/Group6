from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text

DATA = Path(__file__).resolve().parent.parent / "09_Source_Data"
engine = create_engine("mysql+pymysql://root:@localhost/library_dw")


def extract():
    books = pd.read_csv(DATA / "book_transactions.csv", dtype=str)
    books["source_file"] = "book_transactions.csv"

    sheets = pd.read_excel(DATA / "digital_usage.xlsx", sheet_name=None, dtype=str)
    for name, sheet in sheets.items():
        sheet["source_sheet"] = name
    digital = pd.concat(sheets.values(), ignore_index=True)
    digital["source_file"] = "digital_usage.xlsx"

    rooms = pd.read_csv(DATA / "room_bookings.csv", dtype=str)
    rooms["source_file"] = "room_bookings.csv"

    return {"stg_book_transactions": books,
            "stg_digital_usage": digital,
            "stg_room_bookings": rooms}


def load_staging(tables):
    with engine.begin() as conn:
        for table, data in tables.items():
            conn.execute(text(f"TRUNCATE TABLE {table}"))
            data.to_sql(table, conn, if_exists="append", index=False)
            print(f"{table}: {len(data)} rows loaded")


if __name__ == "__main__":
    load_staging(extract())