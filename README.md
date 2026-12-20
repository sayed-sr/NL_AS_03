# EventHive – Database Design & SQL Reports

## Project Overview
EventHive is an event booking system. This project contains the PostgreSQL database design (3 tables), an ERD, and four SQL reports that answer an organizer's questions: which events have never been booked, and how much popular events have earned. One booking can cover several tickets, and a cancellation releases the seats back. No backend or deployment is included.

## Design Considerations
- **Three tables:** `users`, `events`, `bookings`. Attendance (many-to-many between users and events) is modelled through `bookings`, which acts as the junction table. The organizer relationship (`events.organizer_id`) is separate.
- **Money:** all amounts use `NUMERIC(10,2)` (two decimals, no floating-point errors).
- **Price snapshot:** `bookings.total_price` is stored at booking time (`tickets_booked × price`), so later price changes do not change old totals (e.g. event 104 changed from 300 to 350 after booking 7).
- **Cancellation keeps history:** a booking is never deleted; its `status` changes from `confirmed` to `cancelled`. Reports filter on `status = 'confirmed'` where sales/revenue are needed, and use all bookings where history matters (Query 2).
- **Seat integrity:** `CHECK (available_seats >= 0 AND available_seats <= total_seats)`. Triggers set `available_seats = total_seats` on a new event, reduce seats on booking (rejecting it if seats are too few, with a row lock to avoid overbooking), and restore seats on cancellation.
- **Business rules in the database:** an organizer cannot book their own event; only users with role `organizer` can own events; a cancelled booking cannot be re-confirmed; only `status` can change on a booking.
- **Timestamps:** `created_at`/`updated_at` default to `now()`; a trigger refreshes `updated_at` on every update.
- **Foreign keys use `ON DELETE RESTRICT`** so history is not lost accidentally.
- **Dates:** `events.date` is `TIMESTAMPTZ`, so the Dhaka cutoff (`+06`) is compared correctly.

## Tables and Attributes

### users
| Column | Type | Constraints |
|---|---|---|
| id | BIGINT | PK, identity |
| name | VARCHAR(100) | NOT NULL |
| email | VARCHAR(255) | NOT NULL, UNIQUE |
| password | VARCHAR(255) | NOT NULL (hashed) |
| role | VARCHAR(20) | NOT NULL, DEFAULT 'attendee', CHECK in ('attendee','organizer') |
| created_at | TIMESTAMPTZ | NOT NULL, DEFAULT now() |
| updated_at | TIMESTAMPTZ | NOT NULL, DEFAULT now() |

### events
| Column | Type | Constraints |
|---|---|---|
| id | BIGINT | PK, identity |
| title | VARCHAR(150) | NOT NULL (not unique) |
| description | TEXT | NOT NULL |
| category | VARCHAR(50) | NOT NULL |
| date | TIMESTAMPTZ | NOT NULL |
| location | VARCHAR(150) | NOT NULL |
| total_seats | INTEGER | NOT NULL, CHECK > 0 |
| available_seats | INTEGER | NOT NULL, CHECK 0 ≤ value ≤ total_seats (starts equal to total_seats) |
| price | NUMERIC(10,2) | NOT NULL, CHECK ≥ 0 |
| organizer_id | BIGINT | FK → users.id, NOT NULL |
| created_at / updated_at | TIMESTAMPTZ | NOT NULL, DEFAULT now() |

### bookings
| Column | Type | Constraints |
|---|---|---|
| id | BIGINT | PK, identity |
| event_id | BIGINT | FK → events.id, NOT NULL |
| attendee_id | BIGINT | FK → users.id, NOT NULL |
| tickets_booked | INTEGER | NOT NULL, CHECK ≥ 1 |
| total_price | NUMERIC(10,2) | NOT NULL, CHECK ≥ 0 (price at booking time) |
| status | VARCHAR(20) | NOT NULL, DEFAULT 'confirmed', CHECK in ('confirmed','cancelled') |
| created_at / updated_at | TIMESTAMPTZ | NOT NULL, DEFAULT now() |

## Table Relationships
| Relationship | Forward | Reverse | Meaning |
|---|---|---|---|
| users → events (organizes) | 1:N | N:1 | An organizer runs zero or more events; each event has one organizer |
| users → bookings (makes) | 1:N | N:1 | A user makes zero or more bookings; each booking belongs to one user |
| events → bookings (receives) | 1:N | N:1 | An event has zero or more bookings; each booking is for one event |

Users ↔ events attendance is **M:N**, resolved through `bookings`.

## ERD
drawSQL link: **<PASTE YOUR drawSQL VIEWABLE LINK HERE>**

![ERD](./erd.png)

```mermaid
erDiagram
    users  ||--o{ events   : "organizes (1:N / N:1)"
    users  ||--o{ bookings : "makes (1:N / N:1)"
    events ||--o{ bookings : "receives (1:N / N:1)"
    users {
        bigint id PK
        varchar name
        varchar email UK
        varchar password
        varchar role "default attendee"
        timestamptz created_at
        timestamptz updated_at
    }
    events {
        bigint id PK
        varchar title
        text description
        varchar category
        timestamptz date
        varchar location
        int total_seats "> 0"
        int available_seats "0..total_seats"
        numeric price "2 dp, >= 0"
        bigint organizer_id FK
        timestamptz created_at
        timestamptz updated_at
    }
    bookings {
        bigint id PK
        bigint event_id FK
        bigint attendee_id FK
        int tickets_booked ">= 1"
        numeric total_price "2 dp"
        varchar status "confirmed|cancelled"
        timestamptz created_at
        timestamptz updated_at
    }
```

## SQL Queries (`queries.sql`)
- **Query 1 – Booking history:** `INNER JOIN` of bookings, users (the attendee) and events. It returns all 15 bookings, including cancelled ones, ordered by booking ID. Total price is the stored booking total, so price changes do not affect it.
- **Query 2 – Events with no booking history:** `NOT EXISTS` checks that no row in `bookings` has that event ID, whatever its status. Event 106 has only a cancelled booking, so it is correctly excluded. Result: events 103 and 105.
- **Query 3 – Available tech events:** `WHERE category = 'tech' AND available_seats > 0 AND date >= '2027-02-01 09:00:00+06'` with `ORDER BY date, id`. The cutoff is fixed and inclusive, so event 103 appears; event 104 has no seats; event 106 starts too early.
- **Query 4 – Ticket sales and revenue:** filters `status = 'confirmed'` with `WHERE`, groups by `e.id, e.title` (so two "SQL Bootcamp" events stay separate), keeps groups with `HAVING COUNT(b.id) > 2`, and uses `COUNT` and `SUM`. Ordered by revenue descending, then event ID ascending.

All outputs were run in PostgreSQL against the sample data and match the expected results.

## How to run
```bash
createdb eventhive
psql -d eventhive -f schema.sql
psql -d eventhive -f seed.sql      # optional sample data
psql -d eventhive -f queries.sql
```

## Viva Video
Link: **<PASTE YOUR PUBLIC VIDEO LINK HERE>**

## Conclusion
The design keeps three simple tables, uses `bookings` as the bridge for attendance, and enforces the business rules (seat limits, price snapshot, cancellation, organizer rule) inside the database. Because of this, the four reports stay correct when data changes.
