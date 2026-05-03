CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.temperature_data_5minute_pbu
WITH (timescaledb.continuous) AS 
SELECT 
    string_id,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    ARRAY[
        AVG(temp01), AVG(temp02), AVG(temp03), AVG(temp04),
        AVG(temp05), AVG(temp06), AVG(temp07), AVG(temp08),
        AVG(temp09), AVG(temp10), AVG(temp11), AVG(temp12),
        AVG(temp13), AVG(temp14), AVG(temp15), AVG(temp16),
        AVG(temp17), AVG(temp18), AVG(temp19), AVG(temp20),
        AVG(temp21), AVG(temp22), AVG(temp23), AVG(temp24),
        AVG(temp25), AVG(temp26), AVG(temp27), AVG(temp28)
    ] AS temp_avg,

    ARRAY[
        MIN(temp01), MIN(temp02), MIN(temp03), MIN(temp04),
        MIN(temp05), MIN(temp06), MIN(temp07), MIN(temp08),
        MIN(temp09), MIN(temp10), MIN(temp11), MIN(temp12),
        MIN(temp13), MIN(temp14), MIN(temp15), MIN(temp16),
        MIN(temp17), MIN(temp18), MIN(temp19), MIN(temp20),
        MIN(temp21), MIN(temp22), MIN(temp23), MIN(temp24),
        MIN(temp25), MIN(temp26), MIN(temp27), MIN(temp28)
    ] AS temp_min,

    ARRAY[
        MAX(temp01), MAX(temp02), MAX(temp03), MAX(temp04),
        MAX(temp05), MAX(temp06), MAX(temp07), MAX(temp08),
        MAX(temp09), MAX(temp10), MAX(temp11), MAX(temp12),
        MAX(temp13), MAX(temp14), MAX(temp15), MAX(temp16),
        MAX(temp17), MAX(temp18), MAX(temp19), MAX(temp20),
        MAX(temp21), MAX(temp22), MAX(temp23), MAX(temp24),
        MAX(temp25), MAX(temp26), MAX(temp27), MAX(temp28)
    ] AS temp_max

FROM tsdata.temperature_data
GROUP BY string_id, bucket
ORDER BY string_id, bucket DESC;

CREATE INDEX IF NOT EXISTS temperature_data_5minute_pbu_index
ON tsdata.temperature_data_5minute_pbu (string_id, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_5minute_pbu'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.temperature_data_5minute_pbu',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.temperature_data_5minute_pbu TO customer_role;
