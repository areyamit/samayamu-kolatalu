CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.soc_data_5minute_pbu
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    ARRAY[
        AVG(soc01), AVG(soc02), AVG(soc03), AVG(soc04),
        AVG(soc05), AVG(soc06), AVG(soc07), AVG(soc08),
        AVG(soc09), AVG(soc10), AVG(soc11), AVG(soc12),
        AVG(soc13), AVG(soc14), AVG(soc15), AVG(soc16),
        AVG(soc17), AVG(soc18), AVG(soc19), AVG(soc20),
        AVG(soc21), AVG(soc22), AVG(soc23), AVG(soc24),
        AVG(soc25), AVG(soc26), AVG(soc27), AVG(soc28)
    ] AS soc_avg,

    ARRAY[
        MIN(soc01), MIN(soc02), MIN(soc03), MIN(soc04),
        MIN(soc05), MIN(soc06), MIN(soc07), MIN(soc08),
        MIN(soc09), MIN(soc10), MIN(soc11), MIN(soc12),
        MIN(soc13), MIN(soc14), MIN(soc15), MIN(soc16),
        MIN(soc17), MIN(soc18), MIN(soc19), MIN(soc20),
        MIN(soc21), MIN(soc22), MIN(soc23), MIN(soc24),
        MIN(soc25), MIN(soc26), MIN(soc27), MIN(soc28)
    ] AS soc_min,

    ARRAY[
        MAX(soc01), MAX(soc02), MAX(soc03), MAX(soc04),
        MAX(soc05), MAX(soc06), MAX(soc07), MAX(soc08),
        MAX(soc09), MAX(soc10), MAX(soc11), MAX(soc12),
        MAX(soc13), MAX(soc14), MAX(soc15), MAX(soc16),
        MAX(soc17), MAX(soc18), MAX(soc19), MAX(soc20),
        MAX(soc21), MAX(soc22), MAX(soc23), MAX(soc24),
        MAX(soc25), MAX(soc26), MAX(soc27), MAX(soc28)
    ] AS soc_max

FROM tsdata.soc_data
GROUP BY string_id, bucket
ORDER BY string_id, bucket DESC;

CREATE INDEX IF NOT EXISTS soc_data_5minute_pbu_index
ON tsdata.soc_data_5minute_pbu (string_id, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_5minute_pbu'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.soc_data_5minute_pbu',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.soc_data_5minute_pbu TO customer_role;
