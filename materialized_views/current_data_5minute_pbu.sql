CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.current_data_5minute_pbu
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    ARRAY[
        AVG(current01), AVG(current02), AVG(current03), AVG(current04),
        AVG(current05), AVG(current06), AVG(current07), AVG(current08),
        AVG(current09), AVG(current10), AVG(current11), AVG(current12),
        AVG(current13), AVG(current14), AVG(current15), AVG(current16),
        AVG(current17), AVG(current18), AVG(current19), AVG(current20),
        AVG(current21), AVG(current22), AVG(current23), AVG(current24),
        AVG(current25), AVG(current26), AVG(current27), AVG(current28)
    ] AS current_avg,

    ARRAY[
        MIN(current01), MIN(current02), MIN(current03), MIN(current04),
        MIN(current05), MIN(current06), MIN(current07), MIN(current08),
        MIN(current09), MIN(current10), MIN(current11), MIN(current12),
        MIN(current13), MIN(current14), MIN(current15), MIN(current16),
        MIN(current17), MIN(current18), MIN(current19), MIN(current20),
        MIN(current21), MIN(current22), MIN(current23), MIN(current24),
        MIN(current25), MIN(current26), MIN(current27), MIN(current28)
    ] AS current_min,

    ARRAY[
        MAX(current01), MAX(current02), MAX(current03), MAX(current04),
        MAX(current05), MAX(current06), MAX(current07), MAX(current08),
        MAX(current09), MAX(current10), MAX(current11), MAX(current12),
        MAX(current13), MAX(current14), MAX(current15), MAX(current16),
        MAX(current17), MAX(current18), MAX(current19), MAX(current20),
        MAX(current21), MAX(current22), MAX(current23), MAX(current24),
        MAX(current25), MAX(current26), MAX(current27), MAX(current28)
    ] AS current_max,

    ARRAY[
        SUM(current01), SUM(current02), SUM(current03), SUM(current04),
        SUM(current05), SUM(current06), SUM(current07), SUM(current08),
        SUM(current09), SUM(current10), SUM(current11), SUM(current12),
        SUM(current13), SUM(current14), SUM(current15), SUM(current16),
        SUM(current17), SUM(current18), SUM(current19), SUM(current20),
        SUM(current21), SUM(current22), SUM(current23), SUM(current24),
        SUM(current25), SUM(current26), SUM(current27), SUM(current28)
    ] AS current_sum

FROM tsdata.current_data
GROUP BY string_id, bucket;


CREATE INDEX IF NOT EXISTS current_data_5minute_pbu_index
ON tsdata.current_data_5minute_pbu (string_id, bucket DESC);


DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'current_data_5minute_pbu'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.current_data_5minute_pbu',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;


GRANT SELECT ON TABLE tsdata.current_data_5minute_pbu TO customer_role;
