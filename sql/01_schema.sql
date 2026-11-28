-- ============================================================================
-- BookMyShow-Scale Ticketing Backend — MySQL 8.0+ Schema (P1)
-- Engine: InnoDB | Charset: utf8mb4 | Normal Forms: 1NF, 2NF, 3NF, BCNF
-- ============================================================================

CREATE DATABASE IF NOT EXISTS bookmyshow_ticketing
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bookmyshow_ticketing;

-- 1. City
CREATE TABLE city (
    city_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    name        VARCHAR(100)    NOT NULL,
    state       VARCHAR(100)    NOT NULL,
    country     VARCHAR(100)    NOT NULL DEFAULT 'India',
    timezone    VARCHAR(64)     NOT NULL DEFAULT 'Asia/Kolkata',
    created_at  TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (city_id),
    UNIQUE KEY uq_city_state_country (name, state, country)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Theatre
CREATE TABLE theatre (
    theatre_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    city_id       BIGINT UNSIGNED NOT NULL,
    name          VARCHAR(150)    NOT NULL,
    address_line  VARCHAR(255)    NOT NULL,
    pincode       VARCHAR(10)     NOT NULL,
    latitude      DECIMAL(9, 6)   NULL,
    longitude     DECIMAL(9, 6)   NULL,
    is_active     TINYINT(1)      NOT NULL DEFAULT 1,
    created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (theatre_id),
    KEY idx_theatre_city (city_id, is_active),
    CONSTRAINT fk_theatre_city FOREIGN KEY (city_id) REFERENCES city (city_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Screen (Auditorium within a Theatre)
CREATE TABLE screen (
    screen_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    theatre_id   BIGINT UNSIGNED NOT NULL,
    screen_name  VARCHAR(50)     NOT NULL,
    total_seats  INT UNSIGNED    NOT NULL,
    created_at   TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (screen_id),
    UNIQUE KEY uq_theatre_screen (theatre_id, screen_name),
    CONSTRAINT fk_screen_theatre FOREIGN KEY (theatre_id) REFERENCES theatre (theatre_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Seat Category (Lookup: CLASSIC, PRIME, RECLINER, etc.)
CREATE TABLE seat_category (
    seat_category_id  SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    category_name     VARCHAR(50)       NOT NULL,
    PRIMARY KEY (seat_category_id),
    UNIQUE KEY uq_seat_category_name (category_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Seat (Physical Seat Layout per Screen)
CREATE TABLE seat (
    seat_id           BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
    screen_id         BIGINT UNSIGNED   NOT NULL,
    seat_category_id  SMALLINT UNSIGNED NOT NULL,
    row_label         VARCHAR(5)        NOT NULL,
    seat_number       SMALLINT UNSIGNED NOT NULL,
    is_active         TINYINT(1)        NOT NULL DEFAULT 1,
    PRIMARY KEY (seat_id),
    UNIQUE KEY uq_screen_row_seat (screen_id, row_label, seat_number),
    KEY idx_seat_category (seat_category_id),
    CONSTRAINT fk_seat_screen FOREIGN KEY (screen_id) REFERENCES screen (screen_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_seat_category FOREIGN KEY (seat_category_id) REFERENCES seat_category (seat_category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Movie
CREATE TABLE movie (
    movie_id          BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
    title             VARCHAR(200)      NOT NULL,
    duration_minutes  SMALLINT UNSIGNED NOT NULL,
    censor_rating     VARCHAR(10)       NOT NULL,
    release_date      DATE              NOT NULL,
    description       TEXT              NULL,
    created_at        TIMESTAMP         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (movie_id),
    KEY idx_movie_release (release_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Language Lookup
CREATE TABLE language (
    language_id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    language_name  VARCHAR(50)       NOT NULL,
    PRIMARY KEY (language_id),
    UNIQUE KEY uq_language_name (language_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Format Lookup (2D, 3D, IMAX 2D, 4DX, etc.)
CREATE TABLE format (
    format_id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    format_name  VARCHAR(30)       NOT NULL,
    PRIMARY KEY (format_id),
    UNIQUE KEY uq_format_name (format_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Movie Show (Scheduled Screening)
CREATE TABLE movie_show (
    show_id      BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
    movie_id     BIGINT UNSIGNED   NOT NULL,
    screen_id    BIGINT UNSIGNED   NOT NULL,
    language_id  SMALLINT UNSIGNED NOT NULL,
    format_id    SMALLINT UNSIGNED NOT NULL,
    show_date    DATE              NOT NULL,
    start_time   TIME              NOT NULL,
    end_time     TIME              NOT NULL,
    status       ENUM('SCHEDULED', 'HOUSEFULL', 'CANCELLED', 'COMPLETED') NOT NULL DEFAULT 'SCHEDULED',
    created_at   TIMESTAMP         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (show_id),
    UNIQUE KEY uq_screen_date_time (screen_id, show_date, start_time),
    KEY idx_show_date_screen (show_date, screen_id, start_time),
    KEY idx_show_movie_date (movie_id, show_date),
    CONSTRAINT fk_show_movie FOREIGN KEY (movie_id) REFERENCES movie (movie_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_show_screen FOREIGN KEY (screen_id) REFERENCES screen (screen_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_show_language FOREIGN KEY (language_id) REFERENCES language (language_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_show_format FOREIGN KEY (format_id) REFERENCES format (format_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Show Seat Tier Pricing (Price in minor units / paise)
CREATE TABLE show_seat_tier_price (
    show_id           BIGINT UNSIGNED   NOT NULL,
    seat_category_id  SMALLINT UNSIGNED NOT NULL,
    price_paise       INT UNSIGNED      NOT NULL,
    PRIMARY KEY (show_id, seat_category_id),
    CONSTRAINT fk_price_show FOREIGN KEY (show_id) REFERENCES movie_show (show_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_price_category FOREIGN KEY (seat_category_id) REFERENCES seat_category (seat_category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. User Account
CREATE TABLE user_account (
    user_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    full_name   VARCHAR(120)    NOT NULL,
    email       VARCHAR(255)    NOT NULL,
    phone       VARCHAR(20)     NOT NULL,
    created_at  TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_user_email (email),
    UNIQUE KEY uq_user_phone (phone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. Booking
CREATE TABLE booking (
    booking_id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    booking_ref         CHAR(26)        NOT NULL,
    user_id             BIGINT UNSIGNED NOT NULL,
    show_id             BIGINT UNSIGNED NOT NULL,
    status              ENUM('INITIATED', 'HELD', 'CONFIRMED', 'EXPIRED', 'CANCELLED', 'FAILED') NOT NULL DEFAULT 'INITIATED',
    total_amount_paise  INT UNSIGNED    NOT NULL DEFAULT 0,
    hold_expires_at     TIMESTAMP       NULL,
    created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (booking_id),
    UNIQUE KEY uq_booking_ref (booking_ref),
    KEY idx_booking_user (user_id, created_at),
    KEY idx_booking_expiry (status, hold_expires_at),
    CONSTRAINT fk_booking_user FOREIGN KEY (user_id) REFERENCES user_account (user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_booking_show FOREIGN KEY (show_id) REFERENCES movie_show (show_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. Show Seat (High-Concurrency Seat Inventory & Lock Table)
CREATE TABLE show_seat (
    show_seat_id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    show_id             BIGINT UNSIGNED NOT NULL,
    seat_id             BIGINT UNSIGNED NOT NULL,
    status              ENUM('AVAILABLE', 'HELD', 'BOOKED', 'BLOCKED') NOT NULL DEFAULT 'AVAILABLE',
    held_by_booking_id  BIGINT UNSIGNED NULL,
    hold_expires_at     TIMESTAMP       NULL,
    version             INT UNSIGNED    NOT NULL DEFAULT 0,
    updated_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (show_seat_id),
    UNIQUE KEY uq_show_seat (show_id, seat_id),
    KEY idx_show_status_expiry (show_id, status, hold_expires_at),
    KEY idx_held_booking (held_by_booking_id),
    CONSTRAINT fk_show_seat_show FOREIGN KEY (show_id) REFERENCES movie_show (show_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_show_seat_seat FOREIGN KEY (seat_id) REFERENCES seat (seat_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_show_seat_booking FOREIGN KEY (held_by_booking_id) REFERENCES booking (booking_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 14. Booking Seat (Immutable Line Items at Booking Time)
CREATE TABLE booking_seat (
    booking_seat_id  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    booking_id       BIGINT UNSIGNED NOT NULL,
    show_seat_id     BIGINT UNSIGNED NOT NULL,
    price_paise      INT UNSIGNED    NOT NULL,
    created_at       TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (booking_seat_id),
    UNIQUE KEY uq_booking_show_seat (booking_id, show_seat_id),
    KEY idx_booking_seat_show_seat (show_seat_id),
    CONSTRAINT fk_bs_booking FOREIGN KEY (booking_id) REFERENCES booking (booking_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_bs_show_seat FOREIGN KEY (show_seat_id) REFERENCES show_seat (show_seat_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. Payment (Idempotent Payment Tracking)
CREATE TABLE payment (
    payment_id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    booking_id          BIGINT UNSIGNED NOT NULL,
    idempotency_key     VARCHAR(128)    NOT NULL,
    gateway_name        VARCHAR(50)     NOT NULL,
    gateway_order_id    VARCHAR(128)    NOT NULL,
    gateway_payment_id  VARCHAR(128)    NULL,
    amount_paise        INT UNSIGNED    NOT NULL,
    status              ENUM('PENDING', 'CAPTURED', 'FAILED', 'REFUNDED') NOT NULL DEFAULT 'PENDING',
    created_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (payment_id),
    UNIQUE KEY uq_payment_idempotency (idempotency_key),
    UNIQUE KEY uq_gateway_order (gateway_order_id),
    UNIQUE KEY uq_gateway_payment (gateway_payment_id),
    KEY idx_payment_booking (booking_id),
    CONSTRAINT fk_payment_booking FOREIGN KEY (booking_id) REFERENCES booking (booking_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 16. Payment Webhook Event (Idempotent Webhook Deduplication)
CREATE TABLE payment_webhook_event (
    event_id           VARCHAR(128) NOT NULL,
    gateway_name       VARCHAR(50)  NOT NULL,
    event_type         VARCHAR(80)  NOT NULL,
    payload_hash       CHAR(64)     NOT NULL,
    processing_status  ENUM('RECEIVED', 'PROCESSED', 'IGNORED', 'FAILED') NOT NULL DEFAULT 'RECEIVED',
    received_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed_at       TIMESTAMP    NULL,
    PRIMARY KEY (event_id),
    KEY idx_webhook_status (processing_status, received_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
