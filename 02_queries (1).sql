-- View: reservations with user and room details
CREATE OR REPLACE VIEW reservation_details AS
SELECT r.res_id,
       u.name,
       u.last_name,
       rm.name AS room_name,
       rm.location,
       r.reservation_date,
       r.start_time,
       r.end_time,
       r.purpose
FROM RESERVATION r
JOIN USERS u ON r.user_id = u.user_id
JOIN ROOM rm ON r.room_id = rm.room_id;

-- All reservations, in time order
SELECT * FROM reservation_details
ORDER BY start_time;

-- Number of reservations per room (including rooms with none)
SELECT rm.room_id,
       rm.name AS room_name,
       COUNT(r.res_id) AS reservation_count
FROM ROOM rm
LEFT JOIN RESERVATION r ON rm.room_id = r.room_id
GROUP BY rm.room_id, rm.name
ORDER BY rm.room_id;

-- Rooms that have at least one reservation
SELECT rm.room_id,
       rm.name,
       rm.location
FROM ROOM rm
WHERE EXISTS (
    SELECT *
    FROM RESERVATION r
    WHERE r.room_id = rm.room_id
);
