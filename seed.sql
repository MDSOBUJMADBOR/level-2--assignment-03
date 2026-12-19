-- EventHive sample dataset from the B8A3 assignment.
-- Run after schema.sql in a fresh database.
-- Event 104 was initially BDT 300.00; it changed to BDT 350.00 after booking 7.
-- The booking trigger snapshots the price at insertion and adjusts seat availability.

BEGIN;
SET LOCAL TIME ZONE 'Asia/Dhaka';

INSERT INTO users (id, name, email, password, role) OVERRIDING SYSTEM VALUE VALUES
(1, 'Farah Ahmed', 'farah@example.com', '$2y$10$r.R4w8cxfN2s6DvMXL/Kke7.iLPmUeHWwspXppxKuOI/X97vLWkNq', 'organizer'),
(2, 'Sami Khan', 'sami@example.com', '$2y$10$llOw4OXGa8o8SyjsPUumwOs5qm1TXhevkuKA5D7v3rxasLuZBF0FG', 'organizer'),
(3, 'Nadia Islam', 'nadia@example.com', '$2y$10$jwSUz3GemSwvq0VPFLR5O.DdJiA0UXBh5Lq0py/OXz8jVgjm89J42', 'attendee'),
(4, 'Arif Rahman', 'arif@example.com', '$2y$10$ZsYsdQOoi26dCOge9JzlAOUCD9mt7BKJG45rKSAikeDRw1iJJdO7m', 'attendee'),
(5, 'Jui Roy', 'jui@example.com', '$2y$10$/0Tos9aGhI5DiD6dbmLFT.9zSxEjQc1LVOSf36gKd19eUXODC7GnS', 'attendee');

-- Start all events with full capacity. Confirmed booking inserts reduce seats.
INSERT INTO events
(id, title, description, category, date, location, total_seats, available_seats, price, organizer_id)
OVERRIDING SYSTEM VALUE VALUES
(101, 'SQL Bootcamp', 'Practice joins and grouping.', 'tech', '2027-02-12 10:00:00+06', 'Dhaka', 12, 12, 500.00, 1),
(102, 'Acoustic Night', 'Live acoustic music.', 'music', '2027-02-08 18:00:00+06', 'Dhaka', 10, 10, 800.00, 2),
(103, 'Git Workshop', 'Learn Git with a team.', 'tech', '2027-02-01 09:00:00+06', 'Online', 20, 20, 0.00, 1),
(104, 'SQL Bootcamp', 'Explore relational databases.', 'tech', '2027-02-20 10:00:00+06', 'Chattogram', 6, 6, 300.00, 2),
(105, 'Design Lab', 'Build a design system.', 'workshop', '2027-02-18 15:00:00+06', 'Khulna', 25, 25, 350.00, 1),
(106, 'Cloud Basics', 'Learn cloud fundamentals.', 'tech', '2027-01-31 14:00:00+06', 'Online', 15, 15, 250.00, 2),
(107, 'Photo Walk', 'Practice outdoor photography.', 'workshop', '2027-02-14 08:00:00+06', 'Sylhet', 10, 10, 600.00, 2);

-- First bookings, including event 104 bookings at its original BDT 300 price.
INSERT INTO bookings (id, event_id, attendee_id, tickets_booked, total_price, status)
OVERRIDING SYSTEM VALUE VALUES
(1, 101, 3, 2, 1000.00, 'confirmed'),
(2, 102, 4, 4, 3200.00, 'confirmed'),
(3, 101, 2, 1, 500.00, 'confirmed'),
(4, 104, 3, 1, 300.00, 'confirmed'),
(5, 102, 3, 1, 800.00, 'cancelled'),
(6, 101, 5, 3, 1500.00, 'confirmed'),
(7, 104, 4, 2, 600.00, 'confirmed');

-- Price changed after booking 7. Earlier booking totals remain unchanged.
UPDATE events SET price = 350.00 WHERE id = 104;

-- Remaining bookings use the current event prices.
INSERT INTO bookings (id, event_id, attendee_id, tickets_booked, total_price, status)
OVERRIDING SYSTEM VALUE VALUES
(8, 102, 1, 1, 800.00, 'confirmed'),
(9, 104, 5, 1, 350.00, 'confirmed'),
(10, 106, 4, 2, 500.00, 'cancelled'),
(11, 104, 3, 2, 700.00, 'confirmed'),
(12, 101, 4, 2, 1000.00, 'cancelled'),
(13, 107, 3, 2, 1200.00, 'confirmed'),
(14, 107, 5, 2, 1200.00, 'confirmed'),
(15, 107, 1, 1, 600.00, 'confirmed');

-- Align identity sequences after inserting explicit sample IDs.
SELECT setval(pg_get_serial_sequence('users', 'id'), (SELECT MAX(id) FROM users));
SELECT setval(pg_get_serial_sequence('events', 'id'), (SELECT MAX(id) FROM events));
SELECT setval(pg_get_serial_sequence('bookings', 'id'), (SELECT MAX(id) FROM bookings));

COMMIT;
