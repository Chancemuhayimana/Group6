-- Fact tables. They share dim_date, dim_department and dim_student.
USE library_dw;

DROP TABLE IF EXISTS fact_book_loans, fact_digital_downloads, fact_room_bookings;

-- One row per book loan
CREATE TABLE fact_book_loans (
  loan_key           INT AUTO_INCREMENT PRIMARY KEY,
  transaction_id     INT NOT NULL UNIQUE,
  checkout_date_key  INT NOT NULL,
  return_date_key    INT NULL,
  student_key        INT NOT NULL,
  department_key     INT NOT NULL,
  book_key           INT NOT NULL,
  loan_duration_days INT NULL CHECK (loan_duration_days >= 0),
  return_status      VARCHAR(20) NOT NULL,
  FOREIGN KEY (checkout_date_key) REFERENCES dim_date (date_key),
  FOREIGN KEY (return_date_key)   REFERENCES dim_date (date_key),
  FOREIGN KEY (student_key)       REFERENCES dim_student (student_key),
  FOREIGN KEY (department_key)    REFERENCES dim_department (department_key),
  FOREIGN KEY (book_key)          REFERENCES dim_book (book_key)
);

-- One row per digital usage record (the source has no StudentID)
CREATE TABLE fact_digital_downloads (
  download_key      INT AUTO_INCREMENT PRIMARY KEY,
  date_key          INT NOT NULL,
  department_key    INT NOT NULL,
  resource_type_key INT NOT NULL,
  user_type_key     INT NOT NULL,
  download_count    INT NOT NULL CHECK (download_count >= 0),
  duration_minutes  INT NULL CHECK (duration_minutes >= 0),
  FOREIGN KEY (date_key)          REFERENCES dim_date (date_key),
  FOREIGN KEY (department_key)    REFERENCES dim_department (department_key),
  FOREIGN KEY (resource_type_key) REFERENCES dim_resource_type (resource_type_key),
  FOREIGN KEY (user_type_key)     REFERENCES dim_user_type (user_type_key)
);

-- One row per room booking; walk-ins point to the "Unknown" student
CREATE TABLE fact_room_bookings (
  booking_key     INT AUTO_INCREMENT PRIMARY KEY,
  booking_id      INT NOT NULL UNIQUE,
  date_key        INT NOT NULL,
  student_key     INT NOT NULL,
  department_key  INT NOT NULL,
  room_key        INT NOT NULL,
  time_slot_key   INT NOT NULL,
  purpose_key     INT NOT NULL,
  duration_hours  DECIMAL(4,1) NOT NULL CHECK (duration_hours > 0),
  FOREIGN KEY (date_key)       REFERENCES dim_date (date_key),
  FOREIGN KEY (student_key)    REFERENCES dim_student (student_key),
  FOREIGN KEY (department_key) REFERENCES dim_department (department_key),
  FOREIGN KEY (room_key)       REFERENCES dim_room (room_key),
  FOREIGN KEY (time_slot_key)  REFERENCES dim_time_slot (time_slot_key),
  FOREIGN KEY (purpose_key)    REFERENCES dim_purpose (purpose_key)
);
