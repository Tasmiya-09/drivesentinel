import duckdb

duckdb.sql('''
    COPY (
        SELECT
            date,
            serial_number,
            model,
            capacity_bytes,
            failure,
            datacenter,
            smart_5_raw,
            smart_187_raw,
            smart_188_raw,
            smart_197_raw,
            smart_198_raw
        FROM 'data/raw/data_Q2_2026/*.csv'
    ) TO 'data/drive_stats_q2_2026.parquet' (FORMAT PARQUET)
''')

print('Done. Merged file created.')
