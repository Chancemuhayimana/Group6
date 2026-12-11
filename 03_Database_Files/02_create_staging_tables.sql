-- Staging tables hold raw data before cleaning, so source columns are all text
USE library_dw;

-- Source 1: book lending system
CREATE TABLE stg_book_transactions (
  TransactionID    VARCHAR(100),
  StudentID        VARCHAR(100),
  BookISBN         VARCHAR(100),
  CheckoutDate     VARCHAR(100),
  ReturnDate       VARCHAR(100),
  Department       VARCHAR(100),
  BookCategory     VARCHAR(100),
  source_file      VARCHAR(100),
  load_timestamp   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Source 2: digital resources (Excel)
CREATE TABLE stg_digital_usage (
  Date             VARCHAR(100),
  UserType         VARCHAR(100),
  ResourceType     VARCHAR(100),
  Faculty          VARCHAR(100),
  DownloadCount    VARCHAR(100),
  Duration_Minutes VARCHAR(100),
  source_sheet     VARCHAR(100),
  source_file      VARCHAR(100),
  load_timestamp   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Source 3: study room bookings (CSV)
CREATE TABLE stg_room_bookings (
  BookingID        VARCHAR(100),
  RoomNumber       VARCHAR(100),
  BookingDate      VARCHAR(100),
  TimeSlot         VARCHAR(100),
  StudentID        VARCHAR(100),
  DurationHours    VARCHAR(100),
  Purpose          VARCHAR(100),
  source_file      VARCHAR(100),
  load_timestamp   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Rows that fail checks during ETL are recorded here
CREATE TABLE etl_error_log (
  log_id           INT AUTO_INCREMENT PRIMARY KEY,
  source_table     VARCHAR(50),
  record_id        VARCHAR(100),
  error_type       VARCHAR(50),
  error_message    VARCHAR(255),
  logged_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
