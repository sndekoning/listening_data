-- DIM_Playlist: id 0 "Unknown" row.
-- id is set explicitly: AUTOINCREMENT starts at 1, the fact table's
-- DEFAULT 0 requires this row to exist at id 0.
INSERT INTO "DIM_Playlist" (
    "id"
    , "spotify_playlist_uri"   -- NULL, not 'N/A': a real URI may be filled in later
    , "name"
    , "date_created"
    , "date_last_modified"
    , "collaborators"
    , "number_of_followers"
    , "description"
    , "created_at"
    , "updated_at"
) VALUES (
    0
    , NULL
    , 'Unknown'
    , NULL
    , NULL
    , NULL
    , 0
    , NULL
    , current_timestamp
    , current_timestamp
);

-- DIM_Date: populated for the full plausible event range.
-- 2010-01-01 (Spotify launched October 2008) through 2030-12-31.
-- ~7,670 rows; re-run safe via the WHERE NOT EXISTS guard.
WITH RECURSIVE dates(d) AS (
    SELECT date('2010-01-01')
    UNION ALL
    SELECT date(d, '+1 day') FROM dates WHERE d < date('2030-12-31')
)
INSERT INTO "DIM_Date" (
    "id"              -- YYYYMMDD
    , "year"
    , "month"
    , "month_name"
    , "day"
    , "day_of_week"   -- ISO-8601: 1 = Monday ... 7 = Sunday
    , "day_of_week_name"
    , "unix_epoch"    -- seconds, midnight UTC
)
SELECT
    CAST(strftime('%Y%m%d', d) AS INTEGER)
    , CAST(strftime('%Y', d) AS INTEGER)
    , CAST(strftime('%m', d) AS INTEGER)
    , CASE CAST(strftime('%m', d) AS INTEGER)
        WHEN 1 THEN 'January'  WHEN 2 THEN 'February'  WHEN 3 THEN 'March'
        WHEN 4 THEN 'April'    WHEN 5 THEN 'May'        WHEN 6 THEN 'June'
        WHEN 7 THEN 'July'     WHEN 8 THEN 'August'     WHEN 9 THEN 'September'
        WHEN 10 THEN 'October' WHEN 11 THEN 'November'  WHEN 12 THEN 'December'
      END
    , CAST(strftime('%d', d) AS INTEGER)
    , CAST(strftime('%w', d) AS INTEGER) + 1          -- %w: 0=Sunday -> shift to ISO
    , CASE strftime('%w', d)
        WHEN '0' THEN 'Sunday'
        WHEN '1' THEN 'Monday'
        WHEN '2' THEN 'Tuesday'
        WHEN '3' THEN 'Wednesday'
        WHEN '4' THEN 'Thursday'
        WHEN '5' THEN 'Friday'
        WHEN '6' THEN 'Saturday'
      END
    , CAST(strftime('%s', d) AS INTEGER)
FROM dates
WHERE NOT EXISTS (SELECT 1 FROM "DIM_Date" WHERE "DIM_Date"."id" = CAST(strftime('%Y%m%d', d) AS INTEGER));
