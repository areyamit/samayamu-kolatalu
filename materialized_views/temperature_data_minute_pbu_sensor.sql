CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.temperature_data_minute_pbu_sensor
WITH (timescaledb.continuous) AS
SELECT
    string_id,
    sensor_location,
    time_bucket(INTERVAL '1 minute', clock_time) AS bucket,

    MAX(temp01) AS temp01,
    MAX(temp02) AS temp02,
    MAX(temp03) AS temp03,
    MAX(temp04) AS temp04,
    MAX(temp05) AS temp05,
    MAX(temp06) AS temp06,
    MAX(temp07) AS temp07,
    MAX(temp08) AS temp08,
    MAX(temp09) AS temp09,
    MAX(temp10) AS temp10,
    MAX(temp11) AS temp11,
    MAX(temp12) AS temp12,
    MAX(temp13) AS temp13,
    MAX(temp14) AS temp14,
    MAX(temp15) AS temp15,
    MAX(temp16) AS temp16,
    MAX(temp17) AS temp17,
    MAX(temp18) AS temp18,
    MAX(temp19) AS temp19,
    MAX(temp20) AS temp20,
    MAX(temp21) AS temp21,
    MAX(temp22) AS temp22,
    MAX(temp23) AS temp23,
    MAX(temp24) AS temp24,
    MAX(temp25) AS temp25,
    MAX(temp26) AS temp26,
    MAX(temp27) AS temp27,
    MAX(temp28) AS temp28
FROM tsdata.temperature_data
GROUP BY
    string_id,
    sensor_location,
    bucket;


CREATE INDEX IF NOT EXISTS temperature_data_minute_pbu_sensor_index
ON tsdata.temperature_data_minute_pbu_sensor (string_id, bucket DESC);


DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_minute_pbu_sensor'
          AND view_schema = 'tsdata'
    ) THEN
        PERFORM add_continuous_aggregate_policy(
            'tsdata.temperature_data_minute_pbu_sensor',
            start_offset => NULL,
            end_offset   => NULL,
            schedule_interval => INTERVAL '30 seconds' 
        );
    END IF;
END$$;

-- GRANT SELECT ON TABLE tsdata.temperature_data_minute_pbu_sensor TO customer_role;
