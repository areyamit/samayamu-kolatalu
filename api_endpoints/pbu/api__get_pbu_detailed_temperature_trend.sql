-- DROP FUNCTION api.get_pbu_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_temperature_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, temperature numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_minute_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
             Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
             Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;