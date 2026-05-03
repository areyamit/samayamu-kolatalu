CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.soc_data_5minute_avg
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    AVG(
        (
            soc01 + soc02 + soc03 + soc04 + soc05 + soc06 + soc07 + soc08 +
            soc09 + soc10 + soc11 + soc12 + soc13 + soc14 + soc15 + soc16 +
            soc17 + soc18 + soc19 + soc20 + soc21 + soc22 + soc23 + soc24 +
            soc25 + soc26 + soc27 + soc28
        ) / 28::numeric
    ) AS soc_avg,

    MIN(
        LEAST(
            soc01, soc02, soc03, soc04, soc05, soc06, soc07, soc08,
            soc09, soc10, soc11, soc12, soc13, soc14, soc15, soc16,
            soc17, soc18, soc19, soc20, soc21, soc22, soc23, soc24,
            soc25, soc26, soc27, soc28
        )
    ) AS soc_min,

    MAX(
        GREATEST(
            soc01, soc02, soc03, soc04, soc05, soc06, soc07, soc08,
            soc09, soc10, soc11, soc12, soc13, soc14, soc15, soc16,
            soc17, soc18, soc19, soc20, soc21, soc22, soc23, soc24,
            soc25, soc26, soc27, soc28
        )
    ) AS soc_max

FROM tsdata.soc_data
GROUP BY string_id, bucket
ORDER BY string_id, bucket DESC;

CREATE INDEX IF NOT EXISTS soc_data_5minute_avg_index
ON tsdata.soc_data_5minute_avg (string_id, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_5minute_avg'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.soc_data_5minute_avg',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.soc_data_5minute_avg TO customer_role;
