CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.string_power_5minute
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    sensor_location,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    AVG(
        string_current * (
            voltage01 + voltage02 + voltage03 + voltage04 +
            voltage05 + voltage06 + voltage07 + voltage08 +
            voltage09 + voltage10 + voltage11 + voltage12 +
            voltage13 + voltage14 + voltage15 + voltage16 +
            voltage17 + voltage18 + voltage19 + voltage20 +
            voltage21 + voltage22 + voltage23 + voltage24 +
            voltage25 + voltage26 + voltage27 + voltage28
        )
    ) AS string_power,

    AVG(
        voltage01 + voltage02 + voltage03 + voltage04 +
        voltage05 + voltage06 + voltage07 + voltage08 +
        voltage09 + voltage10 + voltage11 + voltage12 +
        voltage13 + voltage14 + voltage15 + voltage16 +
        voltage17 + voltage18 + voltage19 + voltage20 +
        voltage21 + voltage22 + voltage23 + voltage24 +
        voltage25 + voltage26 + voltage27 + voltage28
    ) AS string_voltage_sum,

    AVG(string_current) AS string_current_avg,
    SUM(bus_voltage) AS bus_voltage_sum

FROM tsdata.voltage_data
GROUP BY string_id, sensor_location, bucket
ORDER BY string_id, sensor_location, bucket DESC;

CREATE INDEX IF NOT EXISTS string_power_5minute_index
ON tsdata.string_power_5minute (string_id, sensor_location, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'string_power_5minute'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.string_power_5minute',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.string_power_5minute TO customer_role;
