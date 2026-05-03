CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.step_minute
WITH (timescaledb.continuous) AS
SELECT string_id,
	step_type_id,
	time_bucket(INTERVAL '1 minute', clock_time) AS bucket,
    SUM(ABS(duration)) AS total_duration,
    AVG(ABS(duration)) AS avg_duration,
    AVG(ABS(energy)) AS energy_avg,
    SUM(ABS(energy)) AS energy_sum,
    SUM(ABS(power)) AS power_sum,
    AVG(ABS(power)) AS power_avg
FROM tsdata.step_data
GROUP BY string_id, step_type_id, bucket
ORDER BY string_id, step_type_id, bucket desc;



CREATE INDEX IF NOT EXISTS step_minute_index ON tsdata.step_minute (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'step_minute'and view_schema='tsdata'
    ) THEN

SELECT add_continuous_aggregate_policy('tsdata.step_minute',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');

 END IF;
END$$;

GRANT SELECT ON TABLE tsdata.step_minute TO customer_role;
