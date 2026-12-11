-- Dimension tables for the galaxy schema
USE library_dw;

-- Facts depend on dimensions, so drop facts first (safe to re-run)
DROP TABLE IF EXISTS fact_book_loans, fact_digital_downloads, fact_room_bookings;
DROP TABLE IF EXISTS dim_date, dim_department, dim_student, dim_book,
  dim_resource_type, dim_user_type, dim_room, dim_time_slot, dim_purpose;

-- date_key uses the form YYYYMMDD, for example 20240115
CREATE TABLE dim_date (
  date_key        INT PRIMARY KEY,
  full_date       DATE NOT NULL UNIQUE,
  year_number     SMALLINT NOT NULL,
  quarter_number  TINYINT NOT NULL,
  month_number    TINYINT NOT NULL,
  month_name      VARCHAR(10) NOT NULL,
  week_of_year    TINYINT NOT NULL,
  day_of_month    TINYINT NOT NULL,
  day_name        VARCHAR(10) NOT NULL,
  is_weekend      BOOLEAN NOT NULL
);

CREATE TABLE dim_department (
  department_key  INT AUTO_INCREMENT PRIMARY KEY,
  department_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE dim_student (
  student_key     INT AUTO_INCREMENT PRIMARY KEY,
  student_id      VARCHAR(20) NOT NULL UNIQUE,
  student_level   VARCHAR(20) NOT NULL
);

CREATE TABLE dim_book (
  book_key        INT AUTO_INCREMENT PRIMARY KEY,
  isbn            VARCHAR(20) NOT NULL UNIQUE,
  title           VARCHAR(150) NOT NULL,
  book_category   VARCHAR(50) NOT NULL
);

CREATE TABLE dim_resource_type (
  resource_type_key  INT AUTO_INCREMENT PRIMARY KEY,
  resource_type_name VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE dim_user_type (
  user_type_key   INT AUTO_INCREMENT PRIMARY KEY,
  user_type_name  VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE dim_room (
  room_key        INT AUTO_INCREMENT PRIMARY KEY,
  room_number     VARCHAR(10) NOT NULL UNIQUE
);

CREATE TABLE dim_time_slot (
  time_slot_key   INT AUTO_INCREMENT PRIMARY KEY,
  slot_name       VARCHAR(20) NOT NULL UNIQUE,
  time_range      VARCHAR(20) NOT NULL
);

CREATE TABLE dim_purpose (
  purpose_key     INT AUTO_INCREMENT PRIMARY KEY,
  purpose_name    VARCHAR(50) NOT NULL UNIQUE
);
