CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.voltage_current_data_minute_pbu_sensor
WITH (timescaledb.continuous) AS
SELECT
    string_id,
    sensor_location,
    string_current,
    time_bucket(INTERVAL '1 minute', clock_time) AS bucket,

    MAX(voltage01) AS voltage01,
    MAX(voltage02) AS voltage02,
    MAX(voltage03) AS voltage03,
    MAX(voltage04) AS voltage04,
    MAX(voltage05) AS voltage05,
    MAX(voltage06) AS voltage06,
    MAX(voltage07) AS voltage07,
    MAX(voltage08) AS voltage08,
    MAX(voltage09) AS voltage09,
    MAX(voltage10) AS voltage10,
    MAX(voltage11) AS voltage11,
    MAX(voltage12) AS voltage12,
    MAX(voltage13) AS voltage13,
    MAX(voltage14) AS voltage14,
    MAX(voltage15) AS voltage15,
    MAX(voltage16) AS voltage16,
    MAX(voltage17) AS voltage17,
    MAX(voltage18) AS voltage18,
    MAX(voltage19) AS voltage19,
    MAX(voltage20) AS voltage20,
    MAX(voltage21) AS voltage21,
    MAX(voltage22) AS voltage22,
    MAX(voltage23) AS voltage23,
    MAX(voltage24) AS voltage24,
    MAX(voltage25) AS voltage25,
    MAX(voltage26) AS voltage26,
    MAX(voltage27) AS voltage27,
    MAX(voltage28) AS voltage28
FROM tsdata.voltage_data
GROUP BY
    string_id,
    sensor_location,
    string_current,
    bucket;


CREATE INDEX IF NOT EXISTS voltage_current_data_minute_pbu_sensor_index
ON tsdata.voltage_current_data_minute_pbu_sensor (string_id, bucket DESC);


DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'voltage_current_data_minute_pbu_sensor'
          AND view_schema = 'tsdata'
    ) THEN
        PERFORM add_continuous_aggregate_policy(
            'tsdata.voltage_current_data_minute_pbu_sensor',
            start_offset => NULL,
            end_offset   => NULL,
            schedule_interval => INTERVAL '30 seconds' 
        );
    END IF;
END$$;

-- GRANT SELECT ON TABLE tsdata.voltage_current_data_minute_pbu_sensor TO customer_role;
