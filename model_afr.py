import duckdb

duckdb.sql('''
    COPY (
        SELECT
            model,
            COUNT(*) AS drive_days,
            SUM(failure) AS total_failures,
            SUM(failure) / (COUNT(*) / 365.0) * 100 AS afr_percent
        FROM 'data/drive_stats_q2_2026.parquet'
        GROUP BY model
        HAVING COUNT(*) > 50000
        ORDER BY afr_percent DESC
    ) TO 'data/model_afr.csv' (HEADER, DELIMITER ',')
''')

print('Done. Model AFR table saved.')
