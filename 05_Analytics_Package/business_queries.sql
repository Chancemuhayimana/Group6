-- University Library Analytics: business queries and OLAP operations
-- Run 01 (views) first, then any query.
USE library_dw;

-- VIEW: one "cube" of usage from all three facts.
-- A loan = 1, a booking = 1, a download record = its download_count.
-- usage_no_outliers ignores download records of 1000 or more.
CREATE OR REPLACE VIEW v_usage AS
SELECT checkout_date_key AS date_key, department_key, 'Loans' AS service,
       1 AS usage_count, 1 AS usage_no_outliers
FROM fact_book_loans
UNION ALL
SELECT date_key, department_key, 'Downloads', download_count,
       CASE WHEN download_count >= 1000 THEN 0 ELSE download_count END
FROM fact_digital_downloads
UNION ALL
SELECT date_key, department_key, 'Rooms', 1, 1
FROM fact_room_bookings;

-- Q01 Monthly usage trends with month-over-month change
WITH monthly AS (
  SELECT d.month_number,
         SUM(CASE WHEN u.service = 'Loans' THEN u.usage_count ELSE 0 END) AS loans,
         SUM(CASE WHEN u.service = 'Downloads' THEN u.usage_no_outliers ELSE 0 END) AS downloads,
         SUM(CASE WHEN u.service = 'Rooms' THEN u.usage_count ELSE 0 END) AS bookings
  FROM v_usage u JOIN dim_date d ON d.date_key = u.date_key
  GROUP BY d.month_number
)
SELECT month_number, loans, loans - LAG(loans) OVER (ORDER BY month_number) AS loans_change,
       downloads, downloads - LAG(downloads) OVER (ORDER BY month_number) AS downloads_change,
       bookings, bookings - LAG(bookings) OVER (ORDER BY month_number) AS bookings_change
FROM monthly
ORDER BY month_number;

-- Q02 Departments ranked by total usage (with and without outliers)
SELECT RANK() OVER (ORDER BY SUM(u.usage_no_outliers) DESC) AS dept_rank,
       p.department_name,
       SUM(u.usage_no_outliers) AS total_without_outliers,
       SUM(u.usage_count) AS total_with_outliers
FROM v_usage u JOIN dim_department p ON p.department_key = u.department_key
WHERE p.department_name <> 'Unknown'
GROUP BY p.department_name
ORDER BY dept_rank;

-- Q03 Peak days and time slots for study rooms
SELECT d.day_name, s.slot_name, COUNT(*) AS bookings
FROM fact_room_bookings f
JOIN dim_date d ON d.date_key = f.date_key
JOIN dim_time_slot s ON s.time_slot_key = f.time_slot_key
GROUP BY d.day_name, s.slot_name
ORDER BY bookings DESC;

-- Q04a Top 10 borrowed books
SELECT b.title, b.book_category, COUNT(*) AS loans
FROM fact_book_loans f JOIN dim_book b ON b.book_key = f.book_key
GROUP BY b.book_key, b.title, b.book_category
ORDER BY loans DESC, b.title
LIMIT 10;

-- Q04b Journal downloads by faculty (the source has no journal titles)
SELECT p.department_name, SUM(f.download_count) AS journal_downloads
FROM fact_digital_downloads f
JOIN dim_department p ON p.department_key = f.department_key
JOIN dim_resource_type r ON r.resource_type_key = f.resource_type_key
WHERE r.resource_type_name = 'Journal' AND f.download_count < 1000
GROUP BY p.department_name
ORDER BY journal_downloads DESC
LIMIT 10;

-- Q05 Average loan duration by department and book category
SELECT p.department_name, b.book_category,
       COUNT(f.loan_duration_days) AS returned_loans,
       ROUND(AVG(f.loan_duration_days), 1) AS avg_days,
       MIN(f.loan_duration_days) AS min_days,
       MAX(f.loan_duration_days) AS max_days
FROM fact_book_loans f
JOIN dim_department p ON p.department_key = f.department_key
JOIN dim_book b ON b.book_key = f.book_key
WHERE f.return_status = 'Returned'
GROUP BY p.department_name, b.book_category
ORDER BY p.department_name, b.book_category;

-- Q06a DRILL-DOWN: Year > Quarter > Month (empty cells are subtotals)
SELECT d.year_number, d.quarter_number, d.month_number, SUM(u.usage_no_outliers) AS total_usage
FROM v_usage u JOIN dim_date d ON d.date_key = u.date_key
GROUP BY d.year_number, d.quarter_number, d.month_number WITH ROLLUP;

-- Q06b DRILL-DOWN: Month > Day (September 2024)
SELECT d.full_date, d.day_name, SUM(u.usage_no_outliers) AS total_usage
FROM v_usage u JOIN dim_date d ON d.date_key = u.date_key
WHERE d.year_number = 2024 AND d.month_number = 9
GROUP BY d.full_date, d.day_name
ORDER BY d.full_date;

-- Q07 ROLL-UP: room bookings Week > Month > Total
-- (a week that crosses two months appears under both)
SELECT d.month_number, d.week_of_year, COUNT(*) AS bookings
FROM fact_room_bookings f JOIN dim_date d ON d.date_key = f.date_key
GROUP BY d.month_number, d.week_of_year WITH ROLLUP;

-- Q08 SLICE: Quarter 1 of 2024 only
SELECT u.service, SUM(u.usage_no_outliers) AS total_usage
FROM v_usage u JOIN dim_date d ON d.date_key = u.date_key
WHERE d.year_number = 2024 AND d.quarter_number = 1
GROUP BY u.service;

-- Q09 DICE: Engineering students' digital downloads in March
SELECT r.resource_type_name, t.user_type_name, SUM(f.download_count) AS downloads
FROM fact_digital_downloads f
JOIN dim_date d ON d.date_key = f.date_key
JOIN dim_department p ON p.department_key = f.department_key
JOIN dim_resource_type r ON r.resource_type_key = f.resource_type_key
JOIN dim_user_type t ON t.user_type_key = f.user_type_key
WHERE p.department_name = 'Engineering' AND d.month_number = 3 AND d.year_number = 2024
  AND t.user_type_name IN ('Student', 'Grad Student') AND f.download_count < 1000
GROUP BY r.resource_type_name, t.user_type_name
ORDER BY r.resource_type_name, t.user_type_name;

-- Q10 PIVOT: resource types across departments
SELECT p.department_name,
       SUM(CASE WHEN r.resource_type_name = 'E-book' THEN f.download_count ELSE 0 END) AS ebooks,
       SUM(CASE WHEN r.resource_type_name = 'Journal' THEN f.download_count ELSE 0 END) AS journals,
       SUM(CASE WHEN r.resource_type_name = 'Article' THEN f.download_count ELSE 0 END) AS articles
FROM fact_digital_downloads f
JOIN dim_department p ON p.department_key = f.department_key
JOIN dim_resource_type r ON r.resource_type_key = f.resource_type_key
WHERE f.download_count < 1000
GROUP BY p.department_name
ORDER BY p.department_name;

-- Q11 CORRELATION between loans and journal downloads, by department
-- (department level only: the download source has no StudentID)
WITH x AS (
  SELECT department_key, COUNT(*) AS loans FROM fact_book_loans GROUP BY department_key
), y AS (
  SELECT f.department_key, SUM(f.download_count) AS journals
  FROM fact_digital_downloads f
  JOIN dim_resource_type r ON r.resource_type_key = f.resource_type_key
  WHERE r.resource_type_name = 'Journal' AND f.download_count < 1000
  GROUP BY f.department_key
)
SELECT ROUND((COUNT(*) * SUM(x.loans * y.journals) - SUM(x.loans) * SUM(y.journals)) /
       SQRT((COUNT(*) * SUM(x.loans * x.loans) - SUM(x.loans) * SUM(x.loans)) *
            (COUNT(*) * SUM(y.journals * y.journals) - SUM(y.journals) * SUM(y.journals))), 2)
       AS pearson_r,
       COUNT(*) AS departments
FROM x JOIN y ON y.department_key = x.department_key;

-- Q12 FORECAST: next month (13 = January 2025) using a straight-line trend.
-- A simple estimate from one year; it does not capture seasons.
WITH m AS (
  SELECT u.service, d.month_number AS x, SUM(u.usage_no_outliers) AS y
  FROM v_usage u JOIN dim_date d ON d.date_key = u.date_key
  GROUP BY u.service, d.month_number
), s AS (
  SELECT service, COUNT(*) AS n, SUM(x) AS sx, SUM(y) AS sy, SUM(x * y) AS sxy, SUM(x * x) AS sxx
  FROM m GROUP BY service
)
SELECT service,
       ROUND((n * sxy - sx * sy) / (n * sxx - sx * sx), 1) AS change_per_month,
       ROUND(sy / n + (n * sxy - sx * sy) / (n * sxx - sx * sx) * (13 - 1.0 * sx / n)) AS forecast_next_month
FROM s;

-- Q13 ANOMALY: full weeks below half the level of the surrounding 4 weeks
WITH w AS (
  SELECT d.week_of_year, MIN(d.full_date) AS week_start, SUM(u.usage_no_outliers) AS total_usage
  FROM dim_date d JOIN v_usage u ON u.date_key = d.date_key
  WHERE d.week_of_year < 53
  GROUP BY d.week_of_year
), n AS (
  SELECT week_of_year, week_start, total_usage,
         (SUM(total_usage) OVER (ORDER BY week_of_year ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING) - total_usage) /
         (COUNT(*) OVER (ORDER BY week_of_year ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING) - 1) AS nearby_average
  FROM w
)
SELECT week_start, total_usage, ROUND(nearby_average) AS nearby_average
FROM n
WHERE total_usage < 0.5 * nearby_average;

-- Q14 Undergraduate vs graduate usage per student
SELECT s.student_level, a.service, COUNT(*) AS total,
       ROUND(COUNT(*) / (SELECT COUNT(*) * 1.0 FROM dim_student z
                         WHERE z.student_level = s.student_level), 1) AS per_student
FROM (SELECT student_key, 'Loans' AS service FROM fact_book_loans
      UNION ALL
      SELECT student_key, 'Rooms' FROM fact_room_bookings) a
JOIN dim_student s ON s.student_key = a.student_key
WHERE s.student_level <> 'Unknown'
GROUP BY s.student_level, a.service
ORDER BY a.service, s.student_level;

-- Q15 Most popular study rooms and why
SELECT r.room_number, COUNT(*) AS bookings,
       SUM(CASE WHEN p.purpose_name = 'Study' THEN 1 ELSE 0 END) AS study,
       SUM(CASE WHEN p.purpose_name = 'Group Project' THEN 1 ELSE 0 END) AS group_project,
       SUM(CASE WHEN p.purpose_name = 'Meeting' THEN 1 ELSE 0 END) AS meeting,
       ROUND(AVG(f.duration_hours), 2) AS avg_hours
FROM fact_room_bookings f
JOIN dim_room r ON r.room_key = f.room_key
JOIN dim_purpose p ON p.purpose_key = f.purpose_key
GROUP BY r.room_number
ORDER BY bookings DESC;
