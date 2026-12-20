# EventHive — Event Ticket Booking System

**Batch 8 · Assignment 3 · PostgreSQL**

## Project Overview

EventHive is a PostgreSQL relational database project for an event management and ticket booking platform.  
It stores user accounts (`users`), events (`events`), and ticket bookings (`bookings`), and answers practical questions such as full booking history, events with no booking history, available upcoming tech events, and ticket sales/revenue for popular events.

The project demonstrates relational modeling (primary keys, foreign keys, `CHECK` constraints, triggers, and cardinality) alongside four core SQL query patterns: `INNER JOIN`, `NOT EXISTS`, multi-condition `WHERE` filtering, and grouped aggregation using `GROUP BY`, `HAVING`, `COUNT`, and `SUM`.

---

## Repository Files

| File | Description |
| --- | --- |
| [`schema.sql`](schema.sql) | PostgreSQL database schema (`users`, `events`, `bookings`), constraints, and triggers (`update_updated_at`, `manage_booking_seats`) |
| [`seed.sql`](seed.sql) | Sample EventHive dataset (5 users, 7 events, 15 bookings) including the event `104` price change from BDT `300.00` to `350.00` |
| [`queries.sql`](queries.sql) | The four required PostgreSQL reporting queries (`-- Query 1` to `-- Query 4`) |
| [`README.md`](README.md) | Project documentation, schema overview, relationships, ERD, and query explanations |

---

## Design Considerations

- The database has three tables: `users`, `events`, and `bookings`.
- Every table uses an auto-generated primary key named `id` (`INT GENERATED ALWAYS AS IDENTITY`) and non-null `created_at` and `updated_at` timestamps.
- A trigger function (`update_updated_at()`) automatically refreshes `updated_at` whenever a row is updated in any of the three tables.
- Account roles (`attendee`, `organizer`) and booking statuses (`confirmed`, `cancelled`) use `CHECK` constraints instead of `ENUM` types so allowed values stay explicit and easy to maintain.
- Passwords are stored as hashes (`TEXT`), never plain text.
- Event titles are **not** unique because different events can share the same title (e.g., two `"SQL Bootcamp"` events). Grouping and joining use `events.id` to keep them separate.
- Monetary values use `NUMERIC(10, 2)` to store exact amounts with two decimal places. Free events (`price = 0.00`) are allowed, while negative prices are rejected by `CHECK (price >= 0)`.
- `total_seats` must be positive (`> 0`), and `available_seats` stays between `0` and `total_seats` inclusive.
- A user can book the same event more than once (no `UNIQUE` constraint on `(event_id, attendee_id)`).
- Booking logic is handled by the `manage_booking_seats()` trigger on `bookings`:
  - Prevents an organizer from booking their own event.
  - Locks the event row with `FOR UPDATE` and verifies sufficient `available_seats`.
  - Snapshots `total_price = tickets_booked * events.price` at booking time so later price changes do not affect earlier totals.
  - Deducts `tickets_booked` from `events.available_seats` on insert and restores seats when a booking changes from `'confirmed'` to `'cancelled'`.
  - Keeps cancelled bookings in the table for booking history while excluding them from sales and revenue reports.
  - Blocks re-confirming cancelled bookings and modifying booking details (`event_id`, `attendee_id`, `tickets_booked`, `total_price`) after creation.

---

## Database Tables

### `users` Table
Stores accounts for both attendees and organizers.

| Column | Type | Constraints |
| --- | --- | --- |
| `id` | `INT` | `PRIMARY KEY`, `GENERATED ALWAYS AS IDENTITY` |
| `name` | `VARCHAR(100)` | `NOT NULL` |
| `email` | `VARCHAR(150)` | `NOT NULL`, `UNIQUE` |
| `password` | `TEXT` | `NOT NULL` (hashed password) |
| `role` | `VARCHAR(20)` | `NOT NULL`, `DEFAULT 'attendee'`, `CHECK (role IN ('attendee', 'organizer'))` |
| `created_at` | `TIMESTAMP` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` (auto-updated by trigger) |

### `events` Table
Stores events created by organizers.

| Column | Type | Constraints |
| --- | --- | --- |
| `id` | `INT` | `PRIMARY KEY`, `GENERATED ALWAYS AS IDENTITY` |
| `title` | `VARCHAR(200)` | `NOT NULL` (duplicates allowed) |
| `description` | `TEXT` | `NOT NULL` |
| `category` | `VARCHAR(100)` | `NOT NULL` |
| `date` | `TIMESTAMP` | `NOT NULL` |
| `location` | `VARCHAR(255)` | `NOT NULL` |
| `total_seats` | `INT` | `NOT NULL`, `CHECK (total_seats > 0)` |
| `available_seats` | `INT` | `NOT NULL`, `CHECK (available_seats >= 0 AND available_seats <= total_seats)` |
| `price` | `NUMERIC(10, 2)` | `NOT NULL`, `CHECK (price >= 0)` |
| `organizer_id` | `INT` | `NOT NULL`, `FOREIGN KEY (fk_event_organizer)` → `users(id)` |
| `created_at` | `TIMESTAMP` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` (auto-updated by trigger) |

### `bookings` Table
Stores every booking and resolves the many-to-many attendance relationship between `users` and `events`.

| Column | Type | Constraints |
| --- | --- | --- |
| `id` | `INT` | `PRIMARY KEY`, `GENERATED ALWAYS AS IDENTITY` |
| `event_id` | `INT` | `NOT NULL`, `FOREIGN KEY (fk_booking_event)` → `events(id)` |
| `attendee_id` | `INT` | `NOT NULL`, `FOREIGN KEY (fk_booking_attendee)` → `users(id)` |
| `tickets_booked` | `INT` | `NOT NULL`, `CHECK (tickets_booked >= 1)` |
| `total_price` | `NUMERIC(10, 2)` | `NOT NULL`, `CHECK (total_price >= 0)` (snapshot at booking time) |
| `status` | `VARCHAR(20)` | `NOT NULL`, `DEFAULT 'confirmed'`, `CHECK (status IN ('confirmed', 'cancelled'))` |
| `created_at` | `TIMESTAMP` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` |
| `updated_at` | `TIMESTAMP` | `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` (auto-updated by trigger) |

---

## Table Relationships

Read **1:N** as “one can have many” and **N:1** as “many can belong to one.” Each connector is labeled at both ends.

| Relationship | Forward | Reverse | How to read it |
| --- | :---: | :---: | --- |
| User organizes events | 1:N | N:1 | An organizer can run zero or more events. Each event has one organizer. |
| User makes bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| Event receives bookings | 1:N | N:1 | An event can have zero or more bookings. Each booking is for one event. |

**Attendance is M:N.** A user can attend many events, and an event can have many attendees. This is modeled through `bookings` using the last two relationships above (`users` → `bookings` and `events` → `bookings`). The organizer relationship (`users.id` → `events.organizer_id`) is separate.

---

## ERD

- **Viewable ERD Link:** [EventHive ERD (DrawSQL)](https://drawsql.app/teams/sobuj-madbor/diagrams/erd)

### Rules Shown in the ERD
- **Primary keys (PK):** `users.id`, `events.id`, `bookings.id`
- **Foreign keys (FK):** `events.organizer_id` → `users.id`, `bookings.event_id` → `events.id`, `bookings.attendee_id` → `users.id`
- **Unique values:** `users.email` is `UNIQUE` (`events.title` allows duplicates; `(event_id, attendee_id)` allows repeat bookings)
- **Required fields:** All listed columns are `NOT NULL` (with hashed `users.password`)
- **Defaults:** `users.role` = `'attendee'`, `bookings.status` = `'confirmed'`, `created_at` / `updated_at` = `CURRENT_TIMESTAMP` (auto-refreshed on update)
- **Valid ranges & business rules:**
  - `users.role` ∈ `('attendee', 'organizer')` (an organizer can only book events run by someone else)
  - `events.total_seats > 0`
  - `0 <= events.available_seats <= events.total_seats` (starts equal to `total_seats`)
  - `events.price >= 0` (stored with 2 decimal places; `0.00` allowed)
  - `bookings.tickets_booked >= 1`
  - `bookings.total_price >= 0` (stored with 2 decimal places; snapshot at booking time)
  - `bookings.status` ∈ `('confirmed', 'cancelled')` (cancelling restores seats and keeps booking history)

```mermaid
erDiagram
    users ||--o{ events : "organizes (1:N / N:1)"
    users ||--o{ bookings : "makes bookings (1:N / N:1)"
    events ||--o{ bookings : "receives bookings (1:N / N:1)"

    users {
        int id PK "IDENTITY"
        varchar_100 name "NOT NULL"
        varchar_150 email UK "NOT NULL, UNIQUE"
        text password "NOT NULL (hashed)"
        varchar_20 role "DEFAULT 'attendee'"
        timestamp created_at "NOT NULL"
        timestamp updated_at "NOT NULL"
    }

    events {
        int id PK "IDENTITY"
        varchar_200 title "NOT NULL"
        text description "NOT NULL"
        varchar_100 category "NOT NULL"
        timestamp date "NOT NULL"
        varchar_255 location "NOT NULL"
        int total_seats "CHECK > 0"
        int available_seats "CHECK 0..total_seats"
        numeric_10_2 price "CHECK >= 0"
        int organizer_id FK "-> users.id"
        timestamp created_at "NOT NULL"
        timestamp updated_at "NOT NULL"
    }

    bookings {
        int id PK "IDENTITY"
        int event_id FK "-> events.id"
        int attendee_id FK "-> users.id"
        int tickets_booked "CHECK >= 1"
        numeric_10_2 total_price "CHECK >= 0"
        varchar_20 status "DEFAULT 'confirmed'"
        timestamp created_at "NOT NULL"
        timestamp updated_at "NOT NULL"
    }
```

---

## `queries.sql` Explanation

All four required PostgreSQL queries are saved in [`queries.sql`](queries.sql), in order, each labeled with a comment (`-- Query 1` through `-- Query 4`).

### Query 1 · Booking History (`INNER JOIN`)
**Columns:** `booking_id`, `attendee_name`, `event_id`, `event_title`, `tickets_booked`, `total_price`, `status`  
Joins `bookings` with `users` (`b.attendee_id = u.id`) and `events` (`b.event_id = e.id`) using `INNER JOIN`. Returns all bookings (including cancelled ones) ordered by `b.id ASC`.

### Query 2 · Events with No Booking History (`NOT EXISTS`)
**Columns:** `event_id`, `title`, `category`  
Checks with `NOT EXISTS` whether any row in `bookings` references `e.id`. Events with only cancelled bookings (such as event `106`, *Cloud Basics*) are excluded because they still have booking history.

### Query 3 · Available Tech Events (`WHERE`, `AND`, `ORDER BY`)
**Columns:** `event_id`, `title`, `available_seats`, `price`  
Filters events where `e.category = 'tech'`, `e.available_seats >= 1`, and `e.date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'` (Dhaka cutoff, inclusive). Ordered by `e.date ASC, e.id ASC`.

### Query 4 · Ticket Sales and Revenue (`WHERE`, `GROUP BY`, `HAVING`, `COUNT`, `SUM`)
**Columns:** `event_id`, `title`, `confirmed_bookings`, `tickets_sold`, `revenue`  
Uses `WHERE b.status = 'confirmed'` to remove cancelled bookings before grouping, `GROUP BY e.id, e.title` to keep events with the same title separate, and `HAVING COUNT(b.id) > 2` to keep only events with more than two confirmed bookings. Ordered by `revenue DESC, e.id ASC`.

---

## How to Run

1. Create a fresh PostgreSQL database named `event_booking` and connect to it.
2. Run [`schema.sql`](schema.sql) to create the tables, constraints, and triggers.
3. Run [`seed.sql`](seed.sql) to insert the sample dataset (`5` users, `7` events, `15` bookings).
4. Run [`queries.sql`](queries.sql) to execute all four reporting queries.

---

## Viva Video

- **Viva Video Link:** (https://drive.google.com/file/d/179d9OBusIiV1hqSlndDH1U6ko9t3U-XS/view?usp=sharing)

---

## Conclusion

EventHive demonstrates how a normalized three-table PostgreSQL schema with proper keys, constraints, and triggers maintains data integrity while supporting accurate reporting on booking history, event availability, and ticket revenue.