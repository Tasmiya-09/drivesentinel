WITH flagged AS (
    SELECT
        serial_number,
        date,
        failure,
        LAG(smart_5_raw, 1) OVER (PARTITION BY serial_number ORDER BY date) AS prev_smart5,
        LAG(smart_187_raw, 1) OVER (PARTITION BY serial_number ORDER BY date) AS prev_smart187,
        LAG(smart_188_raw, 1) OVER (PARTITION BY serial_number ORDER BY date) AS prev_smart188,
        LAG(smart_197_raw, 1) OVER (PARTITION BY serial_number ORDER BY date) AS prev_smart197,
        LAG(smart_198_raw, 1) OVER (PARTITION BY serial_number ORDER BY date) AS prev_smart198
    FROM {{ ref('stg_drive_stats') }}
),
labeled AS (
    SELECT
        *,
        CASE
            WHEN prev_smart5 > 0 OR prev_smart187 > 0 OR prev_smart188 > 0
                 OR prev_smart197 > 0 OR prev_smart198 > 0
            THEN 'flagged'
            ELSE 'clean'
        END AS status
    FROM flagged
    WHERE prev_smart5 IS NOT NULL
)
SELECT
    status,
    COUNT(*) AS drive_days,
    SUM(failure) AS total_failures,
    SUM(failure) / (COUNT(*) / 365.0) * 100 AS afr_percent
FROM labeled
GROUP BY status