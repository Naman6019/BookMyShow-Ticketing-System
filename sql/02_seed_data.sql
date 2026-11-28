-- ============================================================================
-- BookMyShow-Scale Ticketing Backend — Sample Seed Data (P1)
-- ============================================================================

USE bookmyshow_ticketing;

-- 1. Cities
INSERT INTO city (city_id, name, state, country, timezone) VALUES
(1, 'Gurugram', 'Haryana', 'India', 'Asia/Kolkata'),
(2, 'Mumbai', 'Maharashtra', 'India', 'Asia/Kolkata');

-- 2. Theatres
INSERT INTO theatre (theatre_id, city_id, name, address_line, pincode, latitude, longitude) VALUES
(1, 1, 'PVR: Ambience Mall, Gurgaon', 'NH-8, Ambience Island, DLF Phase 3', '122002', 28.505000, 77.097000),
(2, 1, 'INOX: WorldMark, Sector 65', 'Golf Course Extension Road, Sector 65', '122018', 28.404000, 77.069000),
(3, 2, 'PVR ICON: Phoenix Palladium, Lower Parel', '462, Senapati Bapat Marg, Lower Parel', '400013', 18.994000, 72.825000);

-- 3. Screens
INSERT INTO screen (screen_id, theatre_id, screen_name, total_seats) VALUES
(1, 1, 'AUDI 1', 120),
(2, 1, 'IMAX', 240),
(3, 1, 'GOLD CLASS', 40),
(4, 2, 'AUDI 2', 150),
(5, 3, 'IMAX LASER', 260);

-- 4. Seat Categories
INSERT INTO seat_category (seat_category_id, category_name) VALUES
(1, 'CLASSIC'),
(2, 'PRIME'),
(3, 'RECLINER');

-- 5. Seats (Sample rows for Screen 1 & Screen 2)
INSERT INTO seat (seat_id, screen_id, seat_category_id, row_label, seat_number) VALUES
(1, 1, 1, 'A', 1),
(2, 1, 1, 'A', 2),
(3, 1, 2, 'E', 5),
(4, 1, 2, 'E', 6),
(5, 1, 3, 'J', 1),
(6, 2, 2, 'F', 10),
(7, 2, 2, 'F', 11),
(8, 2, 3, 'K', 4);

-- 6. Movies
INSERT INTO movie (movie_id, title, duration_minutes, censor_rating, release_date, description) VALUES
(1, 'Dune: Part Three', 165, 'UA 13+', '2026-11-20', 'Paul Atreides faces the consequences of his rule across Arrakis.'),
(2, 'Interstellar (Re-Release)', 169, 'UA', '2014-11-07', 'A team of explorers travel through a wormhole in space.'),
(3, 'Stree 3', 142, 'UA 13+', '2026-11-27', 'The Chanderi gang returns for another supernatural comedy.');

-- 7. Languages
INSERT INTO language (language_id, language_name) VALUES
(1, 'English'),
(2, 'Hindi');

-- 8. Formats
INSERT INTO format (format_id, format_name) VALUES
(1, '2D'),
(2, 'IMAX 2D'),
(3, '4DX');

-- 9. Movie Shows (Next 7 days sample at Theatre 1 on 2026-11-29 & 2026-11-30)
INSERT INTO movie_show (show_id, movie_id, screen_id, language_id, format_id, show_date, start_time, end_time, status) VALUES
(1, 1, 2, 1, 2, '2026-11-29', '10:30:00', '13:15:00', 'SCHEDULED'),
(2, 1, 2, 1, 2, '2026-11-29', '14:15:00', '17:00:00', 'HOUSEFULL'),
(3, 1, 1, 2, 1, '2026-11-29', '18:00:00', '20:45:00', 'SCHEDULED'),
(4, 2, 2, 1, 2, '2026-11-29', '21:15:00', '00:04:00', 'SCHEDULED'),
(5, 3, 1, 2, 1, '2026-11-29', '11:00:00', '13:22:00', 'SCHEDULED'),
(6, 3, 3, 2, 1, '2026-11-29', '19:30:00', '21:52:00', 'SCHEDULED'),
(7, 1, 2, 1, 2, '2026-11-30', '10:30:00', '13:15:00', 'SCHEDULED'),
(8, 3, 4, 2, 1, '2026-11-29', '16:00:00', '18:22:00', 'SCHEDULED');

-- 10. Show Seat Tier Pricing
INSERT INTO show_seat_tier_price (show_id, seat_category_id, price_paise) VALUES
(1, 2, 55000),
(1, 3, 95000),
(3, 1, 28000),
(3, 2, 38000),
(3, 3, 75000);

-- 11. Users
INSERT INTO user_account (user_id, full_name, email, phone) VALUES
(1, 'Naman Manocha', 'naman@example.com', '+919876543210'),
(2, 'Aarav Sharma', 'aarav@example.com', '+919811112222');

-- 12. Bookings
INSERT INTO booking (booking_id, booking_ref, user_id, show_id, status, total_amount_paise, hold_expires_at) VALUES
(1, '01JCX9K2M4N8P0Q2R4S6T8V0W1', 1, 3, 'CONFIRMED', 76000, NULL),
(2, '01JCX9K5A1B3C5D7E9F1G3H5J7', 2, 1, 'HELD', 55000, DATE_ADD(NOW(), INTERVAL 8 MINUTE));

-- 13. Show Seats (Inventory for Show 3 and Show 1)
INSERT INTO show_seat (show_seat_id, show_id, seat_id, status, held_by_booking_id, hold_expires_at, version) VALUES
(1, 3, 1, 'AVAILABLE', NULL, NULL, 0),
(2, 3, 2, 'AVAILABLE', NULL, NULL, 0),
(3, 3, 3, 'BOOKED', 1, NULL, 1),
(4, 3, 4, 'BOOKED', 1, NULL, 1),
(5, 1, 6, 'HELD', 2, DATE_ADD(NOW(), INTERVAL 8 MINUTE), 1),
(6, 1, 7, 'AVAILABLE', NULL, NULL, 0);

-- 14. Booking Seats
INSERT INTO booking_seat (booking_seat_id, booking_id, show_seat_id, price_paise) VALUES
(1, 1, 3, 38000),
(2, 1, 4, 38000),
(3, 2, 5, 55000);

-- 15. Payments
INSERT INTO payment (payment_id, booking_id, idempotency_key, gateway_name, gateway_order_id, gateway_payment_id, amount_paise, status) VALUES
(1, 1, 'idem_01JCX9K2M4N8P0Q2R4S6T8V0W1', 'RAZORPAY', 'order_P9xK2mN8qR', 'pay_P9xL5vB2wZ', 76000, 'CAPTURED');

-- 16. Payment Webhook Events
INSERT INTO payment_webhook_event (event_id, gateway_name, event_type, payload_hash, processing_status, processed_at) VALUES
('evt_razorpay_987654321', 'RAZORPAY', 'payment.captured', 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'PROCESSED', NOW());
