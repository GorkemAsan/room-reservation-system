SET SERVEROUTPUT ON;

BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX idx_reservation_room_date';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -1418 THEN
            RAISE;
        END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_reservation_staff_only
BEFORE INSERT OR UPDATE OF user_id ON reservation
FOR EACH ROW
DECLARE
    v_role users.role%TYPE;
BEGIN
    SELECT role
    INTO v_role
    FROM users
    WHERE user_id = :NEW.user_id;

    IF UPPER(v_role) NOT IN ('ADMIN', 'TEACHER') THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Only Admin or Teacher users can create or own room reservations.'
        );
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'The selected user does not exist.');
END;
/

-- Locks the room until COMMIT or ROLLBACK, so two sessions
-- cannot book it at the same moment (reservation).
CREATE OR REPLACE TRIGGER trg_reservation_lock_room
BEFORE INSERT OR UPDATE ON reservation
FOR EACH ROW
DECLARE
    v_room_id room.room_id%TYPE;
BEGIN
    SELECT room_id
    INTO v_room_id
    FROM room
    WHERE room_id = :NEW.room_id
    FOR UPDATE;
END;
/

-- Locks the room until COMMIT or ROLLBACK, so two sessions
-- cannot book it at the same moment (schedule).
CREATE OR REPLACE TRIGGER trg_schedule_lock_room
BEFORE INSERT OR UPDATE ON schedule
FOR EACH ROW
DECLARE
    v_room_id room.room_id%TYPE;
BEGIN
    SELECT room_id
    INTO v_room_id
    FROM room
    WHERE room_id = :NEW.room_id
    FOR UPDATE;
END;
/

-- Rejects overlapping bookings in the same room (reservation changes).
-- Statement-level, so it can read the table without a mutating-table error.
CREATE OR REPLACE TRIGGER trg_reservation_no_overlap
AFTER INSERT OR UPDATE ON reservation
DECLARE
    v_conflicts NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_conflicts
    FROM reservation r
    WHERE EXISTS (
              SELECT 1 FROM reservation o
              WHERE o.room_id = r.room_id
                AND o.res_id <> r.res_id
                AND o.start_time < r.end_time
                AND r.start_time < o.end_time
          )
       OR EXISTS (
              SELECT 1 FROM schedule s
              WHERE s.room_id = r.room_id
                AND s.start_time < r.end_time
                AND r.start_time < s.end_time
          );

    IF v_conflicts > 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'The room is already booked at this time.');
    END IF;
END;
/

-- Rejects overlapping bookings in the same room (schedule changes).
-- Statement-level, so it can read the table without a mutating-table error.
CREATE OR REPLACE TRIGGER trg_schedule_no_overlap
AFTER INSERT OR UPDATE ON schedule
DECLARE
    v_conflicts NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_conflicts
    FROM schedule s
    WHERE EXISTS (
              SELECT 1 FROM schedule o
              WHERE o.room_id = s.room_id
                AND o.schedule_id <> s.schedule_id
                AND o.start_time < s.end_time
                AND s.start_time < o.end_time
          )
       OR EXISTS (
              SELECT 1 FROM reservation r
              WHERE r.room_id = s.room_id
                AND r.start_time < s.end_time
                AND s.start_time < r.end_time
          );

    IF v_conflicts > 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'The room is already booked at this time.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE add_reservation (
    p_res_id           IN reservation.res_id%TYPE,
    p_user_id          IN reservation.user_id%TYPE,
    p_room_id          IN reservation.room_id%TYPE,
    p_reservation_date IN reservation.reservation_date%TYPE,
    p_start_time       IN reservation.start_time%TYPE,
    p_end_time         IN reservation.end_time%TYPE,
    p_purpose          IN reservation.purpose%TYPE
)
AS
BEGIN
    INSERT INTO reservation (
        res_id,
        user_id,
        room_id,
        reservation_date,
        start_time,
        end_time,
        purpose
    )
    VALUES (
        p_res_id,
        p_user_id,
        p_room_id,
        p_reservation_date,
        p_start_time,
        p_end_time,
        p_purpose
    );
END;
/

CREATE OR REPLACE FUNCTION get_room_reservation_count (
    p_room_id IN reservation.room_id%TYPE
)
RETURN NUMBER
AS
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM reservation
    WHERE room_id = p_room_id;

    RETURN v_count;
END;
/

CREATE INDEX idx_reservation_room_date
ON reservation (room_id, reservation_date);

-- TEST SECTION: uses and deletes IDs 9001-9003. Run on sample data only.
DELETE FROM reservation
WHERE res_id IN (9001, 9002, 9003);

BEGIN
    INSERT INTO reservation (
        res_id,
        user_id,
        room_id,
        reservation_date,
        start_time,
        end_time,
        purpose
    )
    VALUES (
    9001,
    1,
    141,
    DATE '2026-05-10',
    TO_DATE('2026-05-10 10:00:00', 'YYYY-MM-DD HH24:MI:SS'),
    TO_DATE('2026-05-10 11:00:00', 'YYYY-MM-DD HH24:MI:SS'),
    'Unauthorized student reservation'
    );

    DBMS_OUTPUT.PUT_LINE('Unexpected result: student reservation was inserted.');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -20001 THEN
            RAISE;
        END IF;
        DBMS_OUTPUT.PUT_LINE('Expected trigger result: ' || SQLERRM);
END;
/

BEGIN
    add_reservation(
        9002,
        2,
        141,
        DATE '2026-05-10',
        TO_DATE('2026-05-10 12:00:00', 'YYYY-MM-DD HH24:MI:SS'),
        TO_DATE('2026-05-10 13:00:00', 'YYYY-MM-DD HH24:MI:SS'),
        'Reservation inserted through stored procedure'
    );

    DBMS_OUTPUT.PUT_LINE('Procedure result: reservation 9002 was inserted.');
END;
/

BEGIN
    add_reservation(
        9003,
        3,
        141,
        DATE '2026-05-10',
        TO_DATE('2026-05-10 12:30:00', 'YYYY-MM-DD HH24:MI:SS'),
        TO_DATE('2026-05-10 13:30:00', 'YYYY-MM-DD HH24:MI:SS'),
        'Overlapping reservation'
    );

    DBMS_OUTPUT.PUT_LINE('Unexpected result: overlapping reservation was inserted.');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -20003 THEN
            RAISE;
        END IF;
        DBMS_OUTPUT.PUT_LINE('Expected overlap result: ' || SQLERRM);
END;
/

SELECT get_room_reservation_count(141) AS reservation_count_room_141
FROM dual;

BEGIN
    UPDATE reservation
    SET user_id = 1
    WHERE res_id = 9002;

    DBMS_OUTPUT.PUT_LINE('Unexpected result: reservation owner was changed to Student.');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -20001 THEN
            RAISE;
        END IF;
        DBMS_OUTPUT.PUT_LINE('Expected trigger result on UPDATE: ' || SQLERRM);
END;
/

SELECT res_id,
       user_id,
       room_id,
       reservation_date,
       start_time,
       end_time,
       purpose
FROM reservation
WHERE room_id = 141
  AND reservation_date = DATE '2026-05-10';

DELETE FROM reservation
WHERE res_id = 9002;

SELECT get_room_reservation_count(141) AS reservation_count_after_delete
FROM dual;

-- Two classes in the same room must not overlap (room 141 already has 09:00-11:50).
BEGIN
    INSERT INTO schedule (
        schedule_id, room_id, schedule_date, start_time, end_time, course_name
    )
    VALUES (
        9001,
        141,
        DATE '2026-04-05',
        TO_DATE('2026-04-05 10:00', 'YYYY-MM-DD HH24:MI'),
        TO_DATE('2026-04-05 11:00', 'YYYY-MM-DD HH24:MI'),
        'Overlapping class'
    );

    DBMS_OUTPUT.PUT_LINE('Unexpected result: overlapping class was inserted.');
    DELETE FROM schedule WHERE schedule_id = 9001;
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -20003 THEN
            RAISE;
        END IF;
        DBMS_OUTPUT.PUT_LINE('Expected schedule overlap result: ' || SQLERRM);
END;
/

COMMIT;
