CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.voltage_data_5minute_pbu
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    ARRAY[
        AVG(voltage01), AVG(voltage02), AVG(voltage03), AVG(voltage04),
        AVG(voltage05), AVG(voltage06), AVG(voltage07), AVG(voltage08),
        AVG(voltage09), AVG(voltage10), AVG(voltage11), AVG(voltage12),
        AVG(voltage13), AVG(voltage14), AVG(voltage15), AVG(voltage16),
        AVG(voltage17), AVG(voltage18), AVG(voltage19), AVG(voltage20),
        AVG(voltage21), AVG(voltage22), AVG(voltage23), AVG(voltage24),
        AVG(voltage25), AVG(voltage26), AVG(voltage27), AVG(voltage28)
    ] AS voltage_avg,

    ARRAY[
        MIN(voltage01), MIN(voltage02), MIN(voltage03), MIN(voltage04),
        MIN(voltage05), MIN(voltage06), MIN(voltage07), MIN(voltage08),
        MIN(voltage09), MIN(voltage10), MIN(voltage11), MIN(voltage12),
        MIN(voltage13), MIN(voltage14), MIN(voltage15), MIN(voltage16),
        MIN(voltage17), MIN(voltage18), MIN(voltage19), MIN(voltage20),
        MIN(voltage21), MIN(voltage22), MIN(voltage23), MIN(voltage24),
        MIN(voltage25), MIN(voltage26), MIN(voltage27), MIN(voltage28)
    ] AS voltage_min,

    ARRAY[
        MAX(voltage01), MAX(voltage02), MAX(voltage03), MAX(voltage04),
        MAX(voltage05), MAX(voltage06), MAX(voltage07), MAX(voltage08),
        MAX(voltage09), MAX(voltage10), MAX(voltage11), MAX(voltage12),
        MAX(voltage13), MAX(voltage14), MAX(voltage15), MAX(voltage16),
        MAX(voltage17), MAX(voltage18), MAX(voltage19), MAX(voltage20),
        MAX(voltage21), MAX(voltage22), MAX(voltage23), MAX(voltage24),
        MAX(voltage25), MAX(voltage26), MAX(voltage27), MAX(voltage28)
    ] AS voltage_max,

    ARRAY[
        SUM(voltage01), SUM(voltage02), SUM(voltage03), SUM(voltage04),
        SUM(voltage05), SUM(voltage06), SUM(voltage07), SUM(voltage08),
        SUM(voltage09), SUM(voltage10), SUM(voltage11), SUM(voltage12),
        SUM(voltage13), SUM(voltage14), SUM(voltage15), SUM(voltage16),
        SUM(voltage17), SUM(voltage18), SUM(voltage19), SUM(voltage20),
        SUM(voltage21), SUM(voltage22), SUM(voltage23), SUM(voltage24),
        SUM(voltage25), SUM(voltage26), SUM(voltage27), SUM(voltage28)
    ] AS voltage_sum,

    AVG(string_current) AS string_current_avg

FROM tsdata.voltage_data
GROUP BY string_id, bucket
ORDER BY string_id, bucket DESC;

CREATE INDEX IF NOT EXISTS voltage_data_5minute_pbu_index
ON tsdata.voltage_data_5minute_pbu (string_id, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'voltage_data_5minute_pbu'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.voltage_data_5minute_pbu',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.voltage_data_5minute_pbu TO customer_role;
