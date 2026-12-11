-- Sample data for the staging tables (first 8 raw rows of each source, messy on purpose).
USE library_dw;

INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1001','STU-2024-243','978-7490442894','10/10/2024','20/11/2024','Agriculture','Textbook','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1002','STU-2024-233','978-4361393222','08/04/2024','02/05/2024','Business','Fiction','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1003','STU-2024-379','978-1939915527','04/09/2024','29/09/2024','Education','Fiction','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1004','STU-2024-052','978-2503068227','09/04/2024','12/04/2024','EDU','Reference','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1005','STU-2024-141','978-4226113732','10/10/2024','21/10/2024','Law','Fiction','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1006','STU-2024-007','978-8612747444','02/09/2024','04/09/2024','CS','Reference','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1007','STU-2024-059','978-5607762160','07/02/2024','24/02/2024','CompSci','Textbook','book_transactions.csv');
INSERT INTO stg_book_transactions (TransactionID,StudentID,BookISBN,CheckoutDate,ReturnDate,Department,BookCategory,source_file) VALUES ('1008','STU-2024-044','978-7490442894','07/05/2024','16/06/2024','Agriculture','Textbook','book_transactions.csv');

INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5001','Room102','12-Mar-2024','AM','STU-2024-294','2.0','Meeting','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5002','Room103','2024-10-01','Afternoon','STU-2024-124','1.0','Group Project','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5003','Room102','05-Aug-2024','Afternoon','STU-2024-215','3.5','Study','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5004','R-202','2024-02-23','6PM-8PM','STU-2024-204','3.5','Group Project','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5005','Room101','2024-12-16','PM','STU-2024-059','3.5','Group Project','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5006','R-102','2024-02-04','8AM-10AM','STU-2024-167','3.0','Group Project','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5007','Room202','02-Jul-2024','PM','STU-2024-134','2.5','Group Project','room_bookings.csv');
INSERT INTO stg_room_bookings (BookingID,RoomNumber,BookingDate,TimeSlot,StudentID,DurationHours,Purpose,source_file) VALUES ('5008','Room102','23-Jan-2024','AM','STU-2024-244','2.5','Study','room_bookings.csv');

INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('06/04/2024','Student','e-book','CS','2','45','Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('04/16/2024','Student','JOURNAL','Business','1','60','Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('04/24/2024','Faculty','Article','Engr','9',NULL,'Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('01/23/2024','Student','e-book','ENG','1','60','Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('01/01/2024','Faculty','Article','Business','10','60','Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('02/29/2024','Student','E-Book','Education','1',NULL,'Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('05/31/2024','Student','article','Engineering','2','90','Jan-Jun 2024','digital_usage.xlsx');
INSERT INTO stg_digital_usage (Date,UserType,ResourceType,Faculty,DownloadCount,Duration_Minutes,source_sheet,source_file) VALUES ('02/13/2024','Student','JOURNAL','Business','3','60','Jan-Jun 2024','digital_usage.xlsx');
