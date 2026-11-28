-- ============================================================================
-- P2 — List all shows on a given date at a given theatre, with show timings
-- Target DB: MySQL 8.0+
-- ============================================================================

USE bookmyshow_ticketing;

-- Query A: Normalized row-per-show output (ideal for API pagination & seat-count joins)
-- Parameters: theatre_id = 1 ('PVR: Ambience Mall, Gurgaon'), show_date = '2026-11-29'
SELECT
    m.movie_id,
    m.title                                AS movie_title,
    m.censor_rating,
    m.duration_minutes,
    l.language_name                        AS language,
    f.format_name                          AS format,
    sc.screen_id,
    sc.screen_name,
    ms.show_id,
    ms.show_date,
    TIME_FORMAT(ms.start_time, '%h:%i %p') AS show_timing,
    ms.start_time,
    ms.end_time,
    ms.status
FROM movie_show ms
INNER JOIN screen sc
    ON ms.screen_id = sc.screen_id
INNER JOIN theatre t
    ON sc.theatre_id = t.theatre_id
INNER JOIN movie m
    ON ms.movie_id = m.movie_id
INNER JOIN language l
    ON ms.language_id = l.language_id
INNER JOIN format f
    ON ms.format_id = f.format_id
WHERE t.theatre_id = 1
  AND ms.show_date = '2026-11-29'
  AND ms.status IN ('SCHEDULED', 'HOUSEFULL')
ORDER BY m.title ASC, l.language_name ASC, f.format_name ASC, ms.start_time ASC;


-- Query B: UI-grouped output per Movie + Language + Format (matches BookMyShow theatre view)
SELECT
    m.movie_id,
    m.title                                AS movie_title,
    m.censor_rating,
    l.language_name                        AS language,
    f.format_name                          AS format,
    GROUP_CONCAT(
        CONCAT(
            TIME_FORMAT(ms.start_time, '%h:%i %p'),
            ' (', sc.screen_name, ' - ', ms.status, ')'
        )
        ORDER BY ms.start_time ASC
        SEPARATOR ', '
    ) AS show_timings
FROM movie_show ms
INNER JOIN screen sc
    ON ms.screen_id = sc.screen_id
INNER JOIN theatre t
    ON sc.theatre_id = t.theatre_id
INNER JOIN movie m
    ON ms.movie_id = m.movie_id
INNER JOIN language l
    ON ms.language_id = l.language_id
INNER JOIN format f
    ON ms.format_id = f.format_id
WHERE t.theatre_id = 1
  AND ms.show_date = '2026-11-29'
  AND ms.status IN ('SCHEDULED', 'HOUSEFULL')
GROUP BY m.movie_id, m.title, m.censor_rating, l.language_name, f.format_name
ORDER BY m.title ASC, l.language_name ASC, f.format_name ASC;
