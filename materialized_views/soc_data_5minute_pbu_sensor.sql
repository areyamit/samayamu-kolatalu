CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.soc_data_5minute_pbu_sensor
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    sensor_location,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    AVG(soc01) AS soc01,
    AVG(soc02) AS soc02,
    AVG(soc03) AS soc03,
    AVG(soc04) AS soc04,
    AVG(soc05) AS soc05,
    AVG(soc06) AS soc06,
    AVG(soc07) AS soc07,
    AVG(soc08) AS soc08,
    AVG(soc09) AS soc09,
    AVG(soc10) AS soc10,
    AVG(soc11) AS soc11,
    AVG(soc12) AS soc12,
    AVG(soc13) AS soc13,
    AVG(soc14) AS soc14,
    AVG(soc15) AS soc15,
    AVG(soc16) AS soc16,
    AVG(soc17) AS soc17,
    AVG(soc18) AS soc18,
    AVG(soc19) AS soc19,
    AVG(soc20) AS soc20,
    AVG(soc21) AS soc21,
    AVG(soc22) AS soc22,
    AVG(soc23) AS soc23,
    AVG(soc24) AS soc24,
    AVG(soc25) AS soc25,
    AVG(soc26) AS soc26,
    AVG(soc27) AS soc27,
    AVG(soc28) AS soc28

FROM tsdata.soc_data
GROUP BY string_id, sensor_location, bucket;

CREATE INDEX IF NOT EXISTS soc_data_5minute_pbu_sensor_index
ON tsdata.soc_data_5minute_pbu_sensor (string_id, sensor_location, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_5minute_pbu_sensor'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.soc_data_5minute_pbu_sensor',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.soc_data_5minute_pbu_sensor TO customer_role;
