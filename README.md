# BookMyShow-Scale Ticketing Backend — Database Schema & SQL Design (P1 & P2)

A production-grade, **MySQL 8.0+ (InnoDB)** relational schema and query design for a high-concurrency movie ticketing platform (BookMyShow). Designed to satisfy **1NF, 2NF, 3NF, and BCNF**, prevent double-booked seats under heavy contention, support timed seat holds, and process payment webhooks idempotently.

---

## Repository Structure

```text
BookMyShow-Ticketing-System/
├── README.md
├── docs/
│   ├── BookMyShow_Schema_and_SQL_Design.html
│   └── BookMyShow_Schema_and_SQL_Design.pdf
└── sql/
    ├── 01_schema.sql               # P1: MySQL 8.0+ DDL (16 BCNF-compliant tables)
    ├── 02_seed_data.sql            # P1: Sample entries across all tables
    ├── 03_p2_list_shows.sql        # P2: List all shows & timings for a theatre & date
    └── 04_concurrency_locking.sql  # P1: Pessimistic/optimistic locking & webhook idempotency
```

---

## P1 — Entities, Attributes & Table Structures

### 1. Core Venue & Catalog Entities

| Table | Purpose | Primary Key | Key Attributes & Constraints |
| :--- | :--- | :--- | :--- |
| `city` | Cities where theatres operate | `city_id` | `name`, `state`, `country`, `timezone`; `UNIQUE(name, state, country)` |
| `theatre` | Physical cinema venues | `theatre_id` | `city_id` (FK), `name`, `address_line`, `pincode`, `latitude`, `longitude`, `is_active` |
| `screen` | Auditoriums inside a theatre | `screen_id` | `theatre_id` (FK), `screen_name`, `total_seats`; `UNIQUE(theatre_id, screen_name)` |
| `seat_category` | Seat tier lookup (`CLASSIC`, `PRIME`, `RECLINER`) | `seat_category_id` | `category_name` (`UNIQUE`) |
| `seat` | Physical seat layout per screen | `seat_id` | `screen_id` (FK), `seat_category_id` (FK), `row_label`, `seat_number`, `is_active`; `UNIQUE(screen_id, row_label, seat_number)` |
| `movie` | Movie catalog | `movie_id` | `title`, `duration_minutes`, `censor_rating`, `release_date`, `description` |
| `language` | Screening language lookup | `language_id` | `language_name` (`UNIQUE`) |
| `format` | Screening format lookup (`2D`, `IMAX 2D`, `4DX`) | `format_id` | `format_name` (`UNIQUE`) |

### 2. Scheduling, Pricing & Ticketing Entities

| Table | Purpose | Primary Key | Key Attributes & Constraints |
| :--- | :--- | :--- | :--- |
| `movie_show` | Scheduled screening of a movie | `show_id` | `movie_id`, `screen_id`, `language_id`, `format_id` (FKs), `show_date`, `start_time`, `end_time`, `status`; `UNIQUE(screen_id, show_date, start_time)` |
| `show_seat_tier_price` | Ticket price per show & seat category | `(show_id, seat_category_id)` | `price_paise` (integer minor units) |
| `user_account` | Registered customers | `user_id` | `full_name`, `email` (`UNIQUE`), `phone` (`UNIQUE`) |
| `booking` | Customer reservation / order | `booking_id` | `booking_ref` (`UNIQUE` ULID), `user_id` (FK), `show_id` (FK), `status`, `total_amount_paise`, `hold_expires_at` |
| `show_seat` | **Per-show seat inventory & lock table** | `show_seat_id` | `show_id` (FK), `seat_id` (FK), `status` (`AVAILABLE`/`HELD`/`BOOKED`/`BLOCKED`), `held_by_booking_id` (FK), `hold_expires_at`, `version`; `UNIQUE(show_id, seat_id)` |
| `booking_seat` | Immutable line items for a booking | `booking_seat_id` | `booking_id` (FK), `show_seat_id` (FK), `price_paise`; `UNIQUE(booking_id, show_seat_id)` |
| `payment` | Payment gateway transactions | `payment_id` | `booking_id` (FK), `idempotency_key` (`UNIQUE`), `gateway_order_id` (`UNIQUE`), `gateway_payment_id` (`UNIQUE`), `amount_paise`, `status` |
| `payment_webhook_event` | Webhook deduplication log | `event_id` | `gateway_name`, `event_type`, `payload_hash`, `processing_status`, `received_at`, `processed_at` |

---

## Normalization Compliance (1NF, 2NF, 3NF, BCNF)

- **1NF (Atomic Values & No Repeating Groups):**
  - Seat coordinates are split into atomic `row_label` (`A`) and `seat_number` (`1`), never stored as `"A1, A2"`.
  - Languages and formats are normalized into `language` and `format` tables rather than comma-separated strings on `movie`.
  - Booked seats are stored as individual rows in `booking_seat` rather than an array column on `booking`.
- **2NF (No Partial Dependencies):**
  - Every single-column primary key table trivially satisfies 2NF.
  - In the composite-PK table `show_seat_tier_price (show_id, seat_category_id)`, `price_paise` depends on the **entire** key `(show_id, seat_category_id)`.
- **3NF (No Transitive Dependencies):**
  - `theatre_id` is **not** stored on `movie_show` because `show_id -> screen_id -> theatre_id` is a transitive dependency; P2 resolves `theatre` via `movie_show -> screen -> theatre`.
  - `city` attributes (`state`, `country`, `timezone`) live in `city`, not `theatre`.
  - `price_paise` is not stored on `seat_category` (varies by show) or `show_seat` (would duplicate tier price). `booking_seat.price_paise` is an intentional point-in-time financial snapshot of the amount charged at checkout.
- **BCNF (Every Determinant is a Candidate Key):**
  - Every table has a surrogate primary key (`*_id`) or natural primary key (`event_id`, `(show_id, seat_category_id)`), and all alternate natural determinants (`(name, state, country)`, `(theatre_id, screen_name)`, `(screen_id, row_label, seat_number)`, `(show_id, seat_id)`, `(screen_id, show_date, start_time)`, `booking_ref`, `idempotency_key`) are enforced with `UNIQUE` constraints.

---

## High-Concurrency Locking & Hold Strategy

1. **Row-Level Granularity (`show_seat`)**: Materializing 1 row per `(show_id, seat_id)` allows InnoDB to lock only the requested seats without locking the entire show or screen.
2. **Deadlock Prevention**: Transactions sort `seat_id` in ascending order before executing `SELECT ... FOR UPDATE NOWAIT`. Failing fast with `NOWAIT` prevents thread-pool exhaustion during flash-sale bursts.
3. **Redis + MySQL Defense-in-Depth**:
   - **Fast Path (Redis)**: Acquire distributed seat locks via atomic Lua script (`SET NX EX 600`) for 10-minute holds; Redis TTL auto-releases abandoned holds.
   - **Durable Source of Truth (MySQL)**: Persist `status = 'HELD'`, `held_by_booking_id`, and `hold_expires_at` in `show_seat` inside a transaction with conditional `WHERE (status = 'AVAILABLE' OR (status = 'HELD' AND hold_expires_at < NOW()))` and `version` CAS check.
4. **No Lost Holds**: A background sweeper periodically resets expired holds (`status = 'HELD' AND hold_expires_at < NOW()`) in bounded batches (`LIMIT 1000`), and the acquire query itself treats expired holds as claimable.
5. **Idempotent Payment Webhooks**: `payment_webhook_event.event_id` is the `PRIMARY KEY`. `INSERT IGNORE` deduplicates concurrent or retried gateway webhooks before transitioning `booking` to `CONFIRMED` and `show_seat` to `BOOKED`.

---

## P2 — Query: List All Shows on a Given Date at a Given Theatre

See [`sql/03_p2_list_shows.sql`](sql/03_p2_list_shows.sql) for both the normalized row-per-show query (indexed via `idx_show_date_screen`) and the UI-grouped `GROUP_CONCAT` query matching the BookMyShow theatre showtimes view.
