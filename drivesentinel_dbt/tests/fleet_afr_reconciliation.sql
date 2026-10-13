WITH fleet_afr AS (
    SELECT
        SUM(failure) / (COUNT(*) / 365.0) * 100 AS afr_percent
    FROM {{ ref('stg_drive_stats') }}
)
SELECT
    afr_percent,
    1.73 AS published_afr,
    ABS(afr_percent - 1.73) AS difference
FROM fleet_afr
WHERE ABS(afr_percent - 1.73) > 0.3