-- Optional sample data (seats and totals are filled by triggers)
INSERT INTO users (id, name, email, password, role) VALUES
(1,'Farah Ahmed','farah@example.com','hash1','organizer'),
(2,'Sami Khan','sami@example.com','hash2','organizer'),
(3,'Nadia Islam','nadia@example.com','hash3','attendee'),
(4,'Arif Rahman','arif@example.com','hash4','attendee'),
(5,'Jui Roy','jui@example.com','hash5','attendee');

INSERT INTO events (id,title,description,category,date,location,total_seats,price,organizer_id) VALUES
(101,'SQL Bootcamp','Hands-on SQL','tech','2027-02-12 10:00:00+06','Dhaka',12,500.00,1),
(102,'Acoustic Night','Live music','music','2027-02-08 18:00:00+06','Dhaka',10,800.00,2),
(103,'Git Workshop','Git basics','tech','2027-02-01 09:00:00+06','Online',20,0.00,1),
(104,'SQL Bootcamp','Second batch','tech','2027-02-20 10:00:00+06','Chattogram',6,300.00,2),
(105,'Design Lab','Design practice','workshop','2027-02-18 15:00:00+06','Khulna',25,350.00,1),
(106,'Cloud Basics','Intro to cloud','tech','2027-01-31 14:00:00+06','Online',15,250.00,2),
(107,'Photo Walk','City photo walk','workshop','2027-02-14 08:00:00+06','Sylhet',10,600.00,2);

INSERT INTO bookings (id,event_id,attendee_id,tickets_booked) VALUES
(1,101,3,2),(2,102,4,4),(3,101,2,1),(4,104,3,1),(5,102,3,1),(6,101,5,3),(7,104,4,2);
UPDATE events SET price = 350.00 WHERE id = 104;   -- price change after booking 7
INSERT INTO bookings (id,event_id,attendee_id,tickets_booked) VALUES
(8,102,1,1),(9,104,5,1),(10,106,4,2),(11,104,3,2),(12,101,4,2),(13,107,3,2),(14,107,5,2),(15,107,1,1);
UPDATE bookings SET status='cancelled' WHERE id IN (5,10,12);

SELECT setval(pg_get_serial_sequence('users','id'),    (SELECT max(id) FROM users));
SELECT setval(pg_get_serial_sequence('events','id'),   (SELECT max(id) FROM events));
SELECT setval(pg_get_serial_sequence('bookings','id'), (SELECT max(id) FROM bookings));
