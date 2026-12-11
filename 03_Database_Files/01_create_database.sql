-- University Library Analytics: create the warehouse database
-- WARNING: this deletes library_dw and everything in it before recreating it
DROP DATABASE IF EXISTS library_dw;
CREATE DATABASE library_dw CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE library_dw;
