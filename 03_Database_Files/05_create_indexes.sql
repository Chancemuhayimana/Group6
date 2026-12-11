-- Extra indexes for reporting. Primary and foreign keys are already indexed.
-- Run once after 04.
USE library_dw;

-- Drill-down Year > Quarter > Month, and weekly roll-up
CREATE INDEX idx_date_year_quarter_month ON dim_date (year_number, quarter_number, month_number);
CREATE INDEX idx_date_year_week          ON dim_date (year_number, week_of_year);

-- Department reports filtered by period
CREATE INDEX idx_loans_dept_date     ON fact_book_loans (department_key, checkout_date_key);
CREATE INDEX idx_downloads_dept_date ON fact_digital_downloads (department_key, date_key);
CREATE INDEX idx_rooms_dept_date     ON fact_room_bookings (department_key, date_key);

-- Peak times for study rooms
CREATE INDEX idx_rooms_date_slot ON fact_room_bookings (date_key, time_slot_key);
