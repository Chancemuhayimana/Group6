# Database setup (03_Database_Files)

Warehouse: **University Library Analytics** (`library_dw`). Database: MySQL (XAMPP, MariaDB 10.4). ETL: Python 3 with pandas.

## Requirements
- XAMPP with MySQL started (user `root`, empty password by default)
- Python 3 and: `pip install pandas openpyxl sqlalchemy pymysql`

## Step 1: Create the database (phpMyAdmin > SQL tab, run each file in this order)
1. `01_create_database.sql` (drops and re-creates `library_dw`: **deletes existing data**)
2. `02_create_staging_tables.sql` (3 staging tables + `etl_error_log`)
3. `03_create_dimension_tables.sql` (9 dimension tables)
4. `04_create_fact_tables.sql` (3 fact tables)
5. `05_create_indexes.sql` (run once; "Duplicate key name" means they already exist)

You should see 16 tables.

## Step 2: Load the data (from the project folder, in a terminal)
```
python 04_ETL_Files/etl_script.py
python 04_ETL_Files/clean_books.py
python 04_ETL_Files/clean_digital_rooms.py
```
Expected: 3,194 loans, 2,800 downloads, 2,300 room bookings.

## Step 3: Analytics
```
python 05_Analytics_Package/export_results.py
```
This creates the view `v_usage` and `query_results.xlsx`. The queries are in `05_Analytics_Package/business_queries.sql`.

## Step 4: Security (optional demo)
Run `07_Security_Documentation/rbac_setup.sql` as root. It creates roles, demo users, masked and department views.
**The passwords in that file are demo passwords. Never use them for real data.**

## Sample data
`sample_data.sql` inserts a few raw rows into the staging tables. Run it after `02_create_staging_tables.sql` to see messy data before cleaning. The full source files are in `09_Source_Data/` (synthetic practice data).

## Backup
See `07_Security_Documentation/backup_commands.txt`. Always stop MySQL in XAMPP before closing it.
