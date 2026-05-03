CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.current_data_minute_pbu_sensor
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    sensor_location,
    time_bucket(INTERVAL '1 minute', clock_time) AS bucket,
    AVG(current01) AS current01,
    AVG(current02) AS current02,
    AVG(current03) AS current03,
    AVG(current04) AS current04,
    AVG(current05) AS current05,
    AVG(current06) AS current06,
    AVG(current07) AS current07,
    AVG(current08) AS current08,
    AVG(current09) AS current09,
    AVG(current10) AS current10,
    AVG(current11) AS current11,
    AVG(current12) AS current12,
    AVG(current13) AS current13,
    AVG(current14) AS current14,
    AVG(current15) AS current15,
    AVG(current16) AS current16,
    AVG(current17) AS current17,
    AVG(current18) AS current18,
    AVG(current19) AS current19,
    AVG(current20) AS current20,
    AVG(current21) AS current21,
    AVG(current22) AS current22,
    AVG(current23) AS current23,
    AVG(current24) AS current24,
    AVG(current25) AS current25,
    AVG(current26) AS current26,
    AVG(current27) AS current27,
    AVG(current28) AS current28
FROM tsdata.current_data
GROUP BY string_id, sensor_location, bucket;

CREATE INDEX IF NOT EXISTS current_data_minute_pbu_sensor_index
ON tsdata.current_data_minute_pbu_sensor (string_id, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'current_data_minute_pbu_sensor'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.current_data_minute_pbu_sensor',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.current_data_minute_pbu_sensor TO customer_role;
