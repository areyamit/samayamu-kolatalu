CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.temperature_data_minute
WITH (timescaledb.continuous) AS
SELECT string_id, sensor_location,
	time_bucket(INTERVAL '1 minute', clock_time) AS bucket,
	avg((temp01::int+temp02::int+temp03::int+temp04::int+temp05::int+temp06::int+temp07::int+temp08::int+temp09::int+temp10::int+
		temp11::int+temp12::int+temp13::int+temp14::int+temp15::int+temp16::int+temp17::int+temp18::int+temp19::int+temp20::int+
		temp21::int+temp22::int+temp23::int+temp24::int+temp25::int+temp26::int+temp27::int+temp28::int)::numeric/28) as temp_avg,
	min(least(temp01,temp02,temp03,temp04,temp05,temp06,temp07,temp08,temp09,temp10,
			temp11,temp12,temp13,temp14,temp15,temp16,temp17,temp18,temp19,temp20,
			temp21,temp22,temp23,temp24,temp25,temp26,temp27,temp28))::int as temp_min,
	max(greatest(temp01,temp02,temp03,temp04,temp05,temp06,temp07,temp08,temp09,temp10,
			temp11,temp12,temp13,temp14,temp15,temp16,temp17,temp18,temp19,temp20,
			temp21,temp22,temp23,temp24,temp25,temp26,temp27,temp28))::int as temp_max
FROM tsdata.temperature_data
GROUP BY string_id, sensor_location, bucket;

CREATE INDEX IF NOT EXISTS temperature_data_minute_index ON tsdata.temperature_data_minute (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_minute'and view_schema='tsdata'
    ) THEN
SELECT add_continuous_aggregate_policy(
    'tsdata.temperature_data_minute',
    start_offset => NULL,
    end_offset   => NULL,
    schedule_interval => INTERVAL '30 seconds'
);
END IF;
END$$;

GRANT SELECT ON TABLE tsdata.temperature_data_minute TO customer_role;