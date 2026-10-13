import duckdb

duckdb.sql('''
    COPY (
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
            FROM 'data/drive_stats_q2_2026.parquet'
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
    ) TO 'data/smart_lift.csv' (HEADER, DELIMITER ',')
''')

print('Done. SMART lift table saved.')
