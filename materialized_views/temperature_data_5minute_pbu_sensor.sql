CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.temperature_data_5minute_pbu_sensor
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    sensor_location,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    AVG(temp01) AS temp01,
    AVG(temp02) AS temp02,
    AVG(temp03) AS temp03,
    AVG(temp04) AS temp04,
    AVG(temp05) AS temp05,
    AVG(temp06) AS temp06,
    AVG(temp07) AS temp07,
    AVG(temp08) AS temp08,
    AVG(temp09) AS temp09,
    AVG(temp10) AS temp10,
    AVG(temp11) AS temp11,
    AVG(temp12) AS temp12,
    AVG(temp13) AS temp13,
    AVG(temp14) AS temp14,
    AVG(temp15) AS temp15,
    AVG(temp16) AS temp16,
    AVG(temp17) AS temp17,
    AVG(temp18) AS temp18,
    AVG(temp19) AS temp19,
    AVG(temp20) AS temp20,
    AVG(temp21) AS temp21,
    AVG(temp22) AS temp22,
    AVG(temp23) AS temp23,
    AVG(temp24) AS temp24,
    AVG(temp25) AS temp25,
    AVG(temp26) AS temp26,
    AVG(temp27) AS temp27,
    AVG(temp28) AS temp28

FROM tsdata.temperature_data
GROUP BY string_id, sensor_location, bucket
ORDER BY string_id, sensor_location, bucket DESC;

CREATE INDEX IF NOT EXISTS temperature_data_5minute_pbu_sensor_index
ON tsdata.temperature_data_5minute_pbu_sensor (string_id, sensor_location, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_5minute_pbu_sensor'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.temperature_data_5minute_pbu_sensor',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.temperature_data_5minute_pbu_sensor TO customer_role;
