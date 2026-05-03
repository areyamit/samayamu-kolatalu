CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.temperature_data_minute
WITH (timescaledb.continuous) AS
SELECT string_id, sensor_location,
	time_bucket(INTERVAL '1 minute', clock_time) AS bucket,
	avg((temp01+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
		temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
		temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28) as temp_avg,
	min(least(temp01,temp02,temp03,temp04,temp05,temp06,temp07,temp08,temp09,temp10,
			temp11,temp12,temp13,temp14,temp15,temp16,temp17,temp18,temp19,temp20,
			temp21,temp22,temp23,temp24,temp25,temp26,temp27,temp28)) as temp_min,
	max(greatest(temp01,temp02,temp03,temp04,temp05,temp06,temp07,temp08,temp09,temp10,
			temp11,temp12,temp13,temp14,temp15,temp16,temp17,temp18,temp19,temp20,
			temp21,temp22,temp23,temp24,temp25,temp26,temp27,temp28)) as temp_max
FROM tsdata.temperature_data
GROUP BY string_id, sensor_location, bucket
ORDER BY string_id, sensor_location, bucket desc
WITH NO DATA;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_minute'and view_schema='tsdata'
    ) THEN

    REFRESH MATERIALIZED VIEW tsdata.temperature_data_minute;

 END IF;
END$$;