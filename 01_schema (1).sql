-- Room Reservation System: tables and sample data (Oracle)
-- Run order: 01_schema.sql, 02_queries.sql, 03_procedures.sql
-- All names and e-mail addresses are fictional.

CREATE TABLE users (
    user_id   NUMBER PRIMARY KEY,
    name      VARCHAR2(50)  NOT NULL,
    last_name VARCHAR2(50)  NOT NULL,
    email     VARCHAR2(100) NOT NULL UNIQUE,
    role      VARCHAR2(20)  NOT NULL CHECK (role IN ('Student', 'Admin', 'Teacher'))
);

CREATE TABLE room (
    room_id  NUMBER PRIMARY KEY,
    name     VARCHAR2(50) NOT NULL,
    location VARCHAR2(100),
    capacity NUMBER NOT NULL CHECK (capacity > 0),
    type     VARCHAR2(50)
);

CREATE TABLE equipment (
    equipment_id NUMBER PRIMARY KEY,
    name         VARCHAR2(100) NOT NULL
);

CREATE TABLE reservation (
    res_id           NUMBER PRIMARY KEY,
    user_id          NUMBER NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    room_id          NUMBER NOT NULL REFERENCES room(room_id) ON DELETE CASCADE,
    reservation_date DATE NOT NULL,
    start_time       DATE NOT NULL,
    end_time         DATE NOT NULL,
    purpose          VARCHAR2(255),
    CHECK (start_time < end_time),
    CHECK (TRUNC(start_time) = reservation_date AND TRUNC(end_time) = reservation_date)
);

CREATE TABLE schedule (
    schedule_id   NUMBER PRIMARY KEY,
    room_id       NUMBER NOT NULL REFERENCES room(room_id) ON DELETE CASCADE,
    schedule_date DATE NOT NULL,
    start_time    DATE NOT NULL,
    end_time      DATE NOT NULL,
    course_name   VARCHAR2(100) NOT NULL,
    CHECK (start_time < end_time),
    CHECK (TRUNC(start_time) = schedule_date AND TRUNC(end_time) = schedule_date)
);

CREATE TABLE room_equipment (
    room_id      NUMBER NOT NULL REFERENCES room(room_id) ON DELETE CASCADE,
    equipment_id NUMBER NOT NULL REFERENCES equipment(equipment_id) ON DELETE CASCADE,
    quantity     NUMBER DEFAULT 1 NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (room_id, equipment_id)
);

INSERT INTO users VALUES (1, 'Alex', 'Student', 'alex@example.com', 'Student');
INSERT INTO users VALUES (2, 'Adam', 'Admin', 'adam@example.com', 'Admin');
INSERT INTO users VALUES (3, 'Tina', 'Teacher', 'tina@example.com', 'Teacher');

INSERT INTO room VALUES (141, 'D101', 'Building D', 50, 'Lecture Hall');
INSERT INTO room VALUES (425, 'B405', 'Building B', 30, 'Computer Lab');
INSERT INTO room VALUES (213, 'A203', 'Building A', 10, 'Meeting Room');

INSERT INTO equipment VALUES (1, 'Projector');
INSERT INTO equipment VALUES (2, 'Whiteboard');
INSERT INTO equipment VALUES (3, 'Desktop PC');
INSERT INTO equipment VALUES (4, '3D Printer');
INSERT INTO equipment VALUES (5, 'Smart Board');

INSERT INTO reservation VALUES (1, 3, 213, DATE '2026-04-02',
    TO_DATE('2026-04-02 15:00', 'YYYY-MM-DD HH24:MI'),
    TO_DATE('2026-04-02 16:50', 'YYYY-MM-DD HH24:MI'),
    'Project Meeting');
INSERT INTO reservation VALUES (2, 2, 425, DATE '2026-04-09',
    TO_DATE('2026-04-09 12:00', 'YYYY-MM-DD HH24:MI'),
    TO_DATE('2026-04-09 13:50', 'YYYY-MM-DD HH24:MI'),
    'Extra Lab Session');

INSERT INTO schedule VALUES (1, 141, DATE '2026-04-05',
    TO_DATE('2026-04-05 09:00', 'YYYY-MM-DD HH24:MI'),
    TO_DATE('2026-04-05 11:50', 'YYYY-MM-DD HH24:MI'),
    'Database Systems');
INSERT INTO schedule VALUES (2, 425, DATE '2026-04-06',
    TO_DATE('2026-04-06 12:00', 'YYYY-MM-DD HH24:MI'),
    TO_DATE('2026-04-06 13:50', 'YYYY-MM-DD HH24:MI'),
    'Programming');

INSERT INTO room_equipment VALUES (141, 1, 1);
INSERT INTO room_equipment VALUES (141, 2, 2);
INSERT INTO room_equipment VALUES (425, 3, 10);
INSERT INTO room_equipment VALUES (425, 1, 1);
INSERT INTO room_equipment VALUES (213, 2, 1);
INSERT INTO room_equipment VALUES (213, 5, 1);
INSERT INTO room_equipment VALUES (425, 4, 1);

COMMIT;
