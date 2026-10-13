SELECT
    model,
    COUNT(*) AS drive_days,
    SUM(failure) AS total_failures,
    SUM(failure) / (COUNT(*) / 365.0) * 100 AS afr_percent
FROM {{ ref('stg_drive_stats') }}
GROUP BY model
HAVING COUNT(*) > 50000
ORDER BY afr_percent DESC