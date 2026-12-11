-- RBAC setup for library_dw (MariaDB / MySQL). Safe to re-run.
-- DEMO passwords only. Never store real passwords in the repository.
USE library_dw;

-- 1. Which database user belongs to which department
CREATE TABLE IF NOT EXISTS dept_head_access (
  db_user        VARCHAR(50) PRIMARY KEY,
  department_key INT NOT NULL,
  FOREIGN KEY (department_key) REFERENCES dim_department (department_key)
);

REPLACE INTO dept_head_access (db_user, department_key)
SELECT 'head_cs', department_key FROM dim_department WHERE department_name = 'Computer Science';
REPLACE INTO dept_head_access (db_user, department_key)
SELECT 'head_eng', department_key FROM dim_department WHERE department_name = 'Engineering';

-- 2. Masked student view (hides the real StudentID)
CREATE OR REPLACE VIEW v_student_masked AS
SELECT student_key,
       CASE WHEN student_id LIKE 'STU-%'
            THEN CONCAT('STU-****-', RIGHT(student_id, 3))
            ELSE student_id END AS student_id_masked,
       student_level
FROM dim_student;

-- 3. Department-filtered views: a user only sees rows of their own department
CREATE OR REPLACE VIEW v_dept_book_loans AS
SELECT f.* FROM fact_book_loans f
JOIN dept_head_access a ON a.department_key = f.department_key
WHERE a.db_user = SUBSTRING_INDEX(USER(), '@', 1);

CREATE OR REPLACE VIEW v_dept_digital_downloads AS
SELECT f.* FROM fact_digital_downloads f
JOIN dept_head_access a ON a.department_key = f.department_key
WHERE a.db_user = SUBSTRING_INDEX(USER(), '@', 1);

CREATE OR REPLACE VIEW v_dept_room_bookings AS
SELECT f.* FROM fact_room_bookings f
JOIN dept_head_access a ON a.department_key = f.department_key
WHERE a.db_user = SUBSTRING_INDEX(USER(), '@', 1);

-- 4. Roles
CREATE ROLE IF NOT EXISTS lib_admin;
CREATE ROLE IF NOT EXISTS lib_analyst;
CREATE ROLE IF NOT EXISTS lib_dept_head;

-- Admin: full access
GRANT ALL PRIVILEGES ON library_dw.* TO lib_admin;

-- Analyst: read-only on facts, dimensions (not dim_student) and masked view
GRANT SELECT ON library_dw.fact_book_loans        TO lib_analyst;
GRANT SELECT ON library_dw.fact_digital_downloads TO lib_analyst;
GRANT SELECT ON library_dw.fact_room_bookings     TO lib_analyst;
GRANT SELECT ON library_dw.dim_date               TO lib_analyst;
GRANT SELECT ON library_dw.dim_department         TO lib_analyst;
GRANT SELECT ON library_dw.dim_book               TO lib_analyst;
GRANT SELECT ON library_dw.dim_resource_type      TO lib_analyst;
GRANT SELECT ON library_dw.dim_user_type          TO lib_analyst;
GRANT SELECT ON library_dw.dim_room               TO lib_analyst;
GRANT SELECT ON library_dw.dim_time_slot          TO lib_analyst;
GRANT SELECT ON library_dw.dim_purpose            TO lib_analyst;
GRANT SELECT ON library_dw.v_usage                TO lib_analyst;
GRANT SELECT ON library_dw.v_student_masked       TO lib_analyst;

-- Department head: only the filtered views and shared dimensions
GRANT SELECT ON library_dw.v_dept_book_loans        TO lib_dept_head;
GRANT SELECT ON library_dw.v_dept_digital_downloads TO lib_dept_head;
GRANT SELECT ON library_dw.v_dept_room_bookings     TO lib_dept_head;
GRANT SELECT ON library_dw.dim_date                 TO lib_dept_head;
GRANT SELECT ON library_dw.dim_department           TO lib_dept_head;
GRANT SELECT ON library_dw.dim_book                 TO lib_dept_head;
GRANT SELECT ON library_dw.dim_resource_type        TO lib_dept_head;
GRANT SELECT ON library_dw.dim_user_type            TO lib_dept_head;
GRANT SELECT ON library_dw.dim_room                 TO lib_dept_head;
GRANT SELECT ON library_dw.dim_time_slot            TO lib_dept_head;
GRANT SELECT ON library_dw.dim_purpose              TO lib_dept_head;
GRANT SELECT ON library_dw.v_student_masked         TO lib_dept_head;

-- 5. Demo users
CREATE USER IF NOT EXISTS 'admin_user'@'localhost'   IDENTIFIED BY 'AdminDemo2026';
CREATE USER IF NOT EXISTS 'analyst_user'@'localhost' IDENTIFIED BY 'AnalystDemo2026';
CREATE USER IF NOT EXISTS 'head_cs'@'localhost'      IDENTIFIED BY 'HeadCsDemo2026';
CREATE USER IF NOT EXISTS 'head_eng'@'localhost'     IDENTIFIED BY 'HeadEngDemo2026';

GRANT lib_admin     TO 'admin_user'@'localhost';
GRANT lib_analyst   TO 'analyst_user'@'localhost';
GRANT lib_dept_head TO 'head_cs'@'localhost';
GRANT lib_dept_head TO 'head_eng'@'localhost';

SET DEFAULT ROLE lib_admin     FOR 'admin_user'@'localhost';
SET DEFAULT ROLE lib_analyst   FOR 'analyst_user'@'localhost';
SET DEFAULT ROLE lib_dept_head FOR 'head_cs'@'localhost';
SET DEFAULT ROLE lib_dept_head FOR 'head_eng'@'localhost';
