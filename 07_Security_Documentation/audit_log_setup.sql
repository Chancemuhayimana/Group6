-- Audit log using the built-in general log written to a table.
-- Run as root in phpMyAdmin (SQL tab, not inside a database).
-- The server_audit plugin is not included in XAMPP; use it in production.
SET GLOBAL log_output = 'TABLE';
SET GLOBAL general_log = 'ON';

CREATE OR REPLACE VIEW library_dw.v_audit_log AS
SELECT event_time,
       SUBSTRING_INDEX(user_host, '[', 1) AS db_user,
       command_type,
       CONVERT(argument USING utf8) AS query_text
FROM mysql.general_log
WHERE command_type IN ('Connect', 'Query');

-- Evidence query:
-- SELECT * FROM library_dw.v_audit_log WHERE db_user = 'head_cs' ORDER BY event_time DESC LIMIT 10;

-- Turn the log off after the demo (it grows quickly):
-- SET GLOBAL general_log = 'OFF';
