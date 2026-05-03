CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.soc_data_minute_pbu_sensor
WITH (timescaledb.continuous) AS
SELECT
    string_id,
    sensor_location,
    time_bucket(INTERVAL '1 minute', clock_time) AS bucket,

    MAX(soc01) AS soc01,
    MAX(soc02) AS soc02,
    MAX(soc03) AS soc03,
    MAX(soc04) AS soc04,
    MAX(soc05) AS soc05,
    MAX(soc06) AS soc06,
    MAX(soc07) AS soc07,
    MAX(soc08) AS soc08,
    MAX(soc09) AS soc09,
    MAX(soc10) AS soc10,
    MAX(soc11) AS soc11,
    MAX(soc12) AS soc12,
    MAX(soc13) AS soc13,
    MAX(soc14) AS soc14,
    MAX(soc15) AS soc15,
    MAX(soc16) AS soc16,
    MAX(soc17) AS soc17,
    MAX(soc18) AS soc18,
    MAX(soc19) AS soc19,
    MAX(soc20) AS soc20,
    MAX(soc21) AS soc21,
    MAX(soc22) AS soc22,
    MAX(soc23) AS soc23,
    MAX(soc24) AS soc24,
    MAX(soc25) AS soc25,
    MAX(soc26) AS soc26,
    MAX(soc27) AS soc27,
    MAX(soc28) AS soc28
FROM tsdata.soc_data
GROUP BY
    string_id,
    sensor_location,
    bucket;


CREATE INDEX IF NOT EXISTS soc_data_minute_pbu_sensor_index
ON tsdata.soc_data_minute_pbu_sensor (string_id, bucket DESC);


DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_minute_pbu_sensor'
          AND view_schema = 'tsdata'
    ) THEN
        PERFORM add_continuous_aggregate_policy(
            'tsdata.soc_data_minute_pbu_sensor',
            start_offset => NULL,
            end_offset   => NULL,
            schedule_interval => INTERVAL '30 seconds' 
        );
    END IF;
END$$;

-- GRANT SELECT ON TABLE tsdata.soc_data_minute_pbu_sensor TO customer_role;
