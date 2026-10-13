SELECT
    date,
    COUNT(*) AS active_drives,
    SUM(failure) AS failures
FROM {{ ref('stg_drive_stats') }}
GROUP BY date
ORDER BY date