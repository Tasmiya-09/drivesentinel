WITH last_day AS (
    SELECT
        serial_number,
        model,
        date,
        failure,
        smart_5_raw,
        smart_187_raw,
        smart_188_raw,
        smart_197_raw,
        smart_198_raw
    FROM {{ ref('stg_drive_stats') }}
    WHERE date = (SELECT MAX(date) FROM {{ ref('stg_drive_stats') }})
),
flags_counted AS (
    SELECT
        serial_number,
        model,
        (CASE WHEN smart_5_raw > 0 THEN 1 ELSE 0 END
       + CASE WHEN smart_187_raw > 0 THEN 1 ELSE 0 END
       + CASE WHEN smart_188_raw > 0 THEN 1 ELSE 0 END
       + CASE WHEN smart_197_raw > 0 THEN 1 ELSE 0 END
       + CASE WHEN smart_198_raw > 0 THEN 1 ELSE 0 END) AS flag_count
    FROM last_day
    WHERE failure = 0
)
SELECT serial_number, model, flag_count
FROM flags_counted
WHERE flag_count > 0
ORDER BY flag_count DESC, serial_number