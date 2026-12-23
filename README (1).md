# Room Reservation System

Oracle database for room reservations, course schedules and equipment.
Started as a Database Systems course project during my Erasmus+ exchange at Brno University of Technology, and extended afterwards.

## Features
- Six related tables with primary, foreign key and check constraints
- A view and reporting queries (JOIN, GROUP BY, EXISTS)
- PL/SQL stored procedure, function and index
- Triggers: only Admin and Teacher users can own reservations; overlapping bookings are rejected

## How to run
Run on an empty Oracle schema, in order: `01_schema.sql`, `02_queries.sql`, `03_procedures.sql`.

## Diagram
```mermaid
erDiagram
    USERS ||--o{ RESERVATION : makes
    ROOM ||--o{ RESERVATION : has
    ROOM ||--o{ SCHEDULE : hosts
    ROOM ||--o{ ROOM_EQUIPMENT : contains
    EQUIPMENT ||--o{ ROOM_EQUIPMENT : "placed in"
    USERS { number user_id PK
        string name
        string last_name
        string email
        string role }
    ROOM { number room_id PK
        string name
        string location
        number capacity
        string type }
    RESERVATION { number res_id PK
        number user_id FK
        number room_id FK
        date reservation_date
        date start_time
        date end_time
        string purpose }
    SCHEDULE { number schedule_id PK
        number room_id FK
        date schedule_date
        date start_time
        date end_time
        string course_name }
    ROOM_EQUIPMENT { number room_id PK, FK
        number equipment_id PK, FK
        number quantity }
    EQUIPMENT { number equipment_id PK
        string name }
```

## Concurrency
A booking locks its room row until the transaction ends. A second session booking the same room waits, then checks for overlaps against the committed data (default READ COMMITTED isolation).

## Testing
Tested on Oracle FreeSQL. Concurrent booking from two sessions has not been tested.
