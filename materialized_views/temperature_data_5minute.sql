CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.temperature_data_5minute
WITH (timescaledb.continuous) AS
SELECT 
    string_id,
    sensor_location,
    time_bucket(INTERVAL '5 minute', clock_time) AS bucket,

    AVG(
        (
            temp01::integer + temp02::integer + temp03::integer + temp04::integer +
            temp05::integer + temp06::integer + temp07::integer + temp08::integer +
            temp09::integer + temp10::integer + temp11::integer + temp12::integer +
            temp13::integer + temp14::integer + temp15::integer + temp16::integer +
            temp17::integer + temp18::integer + temp19::integer + temp20::integer +
            temp21::integer + temp22::integer + temp23::integer + temp24::integer +
            temp25::integer + temp26::integer + temp27::integer + temp28::integer
        )::numeric / 28::numeric
    ) AS temp_avg,

    MIN(
        LEAST(
            temp01, temp02, temp03, temp04, temp05, temp06, temp07, temp08,
            temp09, temp10, temp11, temp12, temp13, temp14, temp15, temp16,
            temp17, temp18, temp19, temp20, temp21, temp22, temp23, temp24,
            temp25, temp26, temp27, temp28
        )
    )::integer AS temp_min,

    MAX(
        GREATEST(
            temp01, temp02, temp03, temp04, temp05, temp06, temp07, temp08,
            temp09, temp10, temp11, temp12, temp13, temp14, temp15, temp16,
            temp17, temp18, temp19, temp20, temp21, temp22, temp23, temp24,
            temp25, temp26, temp27, temp28
        )
    )::integer AS temp_max

FROM tsdata.temperature_data
GROUP BY string_id, sensor_location, bucket
ORDER BY string_id, sensor_location, bucket DESC;

CREATE INDEX IF NOT EXISTS temperature_data_5minute_index
ON tsdata.temperature_data_5minute (string_id, sensor_location, bucket DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_5minute'
          AND view_schema = 'tsdata'
    ) THEN

        PERFORM add_continuous_aggregate_policy(
            'tsdata.temperature_data_5minute',
            start_offset => NULL,
            end_offset => NULL,
            schedule_interval => INTERVAL '30 seconds'
        );

    END IF;
END$$;

GRANT SELECT ON TABLE tsdata.temperature_data_5minute TO customer_role;
