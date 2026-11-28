-- ============================================================================
-- High-Concurrency Seat Locking, Hold Expiry & Idempotent Webhook SQL Patterns
-- Target DB: MySQL 8.0+ (InnoDB)
-- ============================================================================

USE bookmyshow_ticketing;

-- 1. Pessimistic Seat Hold Acquisition (Transactional, Deadlock-Safe)
-- Application MUST sort seat_id list in ascending order before acquiring row locks
-- to prevent circular lock wait deadlocks across concurrent transactions.
-- Uses FOR UPDATE NOWAIT (or SKIP LOCKED) to fail fast instead of queueing threads.

START TRANSACTION;

-- Lock target show_seat rows in deterministic order
SELECT show_seat_id, status, hold_expires_at, version
FROM show_seat
WHERE show_id = 3
  AND seat_id IN (1, 2)
ORDER BY seat_id ASC
FOR UPDATE NOWAIT;

-- Conditional update: only claim if AVAILABLE or hold has expired
UPDATE show_seat
SET status             = 'HELD',
    held_by_booking_id = 2,
    hold_expires_at    = DATE_ADD(NOW(), INTERVAL 10 MINUTE),
    version            = version + 1
WHERE show_id = 3
  AND seat_id IN (1, 2)
  AND (
      status = 'AVAILABLE'
      OR (status = 'HELD' AND hold_expires_at < NOW())
  );

-- Application checks ROW_COUNT() == 2 (expected seat count); otherwise ROLLBACK!
COMMIT;


-- 2. Optimistic Locking Alternative (Versioned CAS Update without long row locks)
-- Useful when Redis already serialized the initial hold and MySQL acts as durable guard.
UPDATE show_seat
SET status             = 'HELD',
    held_by_booking_id = 2,
    hold_expires_at    = DATE_ADD(NOW(), INTERVAL 10 MINUTE),
    version            = version + 1
WHERE show_id = 3
  AND seat_id = 1
  AND version = 0
  AND (
      status = 'AVAILABLE'
      OR (status = 'HELD' AND hold_expires_at < NOW())
  );


-- 3. Automatic Hold Expiry Sweep (Background Worker / Cron / Redis Keyspace Fallback)
START TRANSACTION;

UPDATE show_seat
SET status             = 'AVAILABLE',
    held_by_booking_id = NULL,
    hold_expires_at    = NULL,
    version            = version + 1
WHERE status = 'HELD'
  AND hold_expires_at < NOW()
LIMIT 1000;

UPDATE booking
SET status = 'EXPIRED'
WHERE status = 'HELD'
  AND hold_expires_at < NOW()
LIMIT 1000;

COMMIT;


-- 4. Idempotent Payment Webhook Processing
-- Step A: Insert into payment_webhook_event; duplicate event_id is safely ignored.
INSERT IGNORE INTO payment_webhook_event (
    event_id, gateway_name, event_type, payload_hash, processing_status
) VALUES (
    'evt_razorpay_987654321', 'RAZORPAY', 'payment.captured',
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'RECEIVED'
);
-- If ROW_COUNT() = 0 -> webhook already seen, return HTTP 200 immediately.
