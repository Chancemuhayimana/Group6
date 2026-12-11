import re
from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text

HERE = Path(__file__).resolve().parent
engine = create_engine("mysql+pymysql://root:@localhost/library_dw")

sql = (HERE / "business_queries.sql").read_text(encoding="utf-8")
view = re.search(r"CREATE OR REPLACE VIEW.*?;", sql, re.S).group()
# Each query starts at a "-- Qxx" comment and ends at its semicolon
queries = re.findall(r"^-- (Q\d+[ab]?)[^\n]*\n(.*?);[ \t]*$", sql, re.S | re.M)

with engine.begin() as conn, pd.ExcelWriter(HERE / "query_results.xlsx") as excel:
    conn.execute(text(view))
    for name, query in queries:
        result = pd.read_sql(text(query), conn)
        result.to_excel(excel, sheet_name=name, index=False)
        print(f"{name}: {len(result)} rows")
