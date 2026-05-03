-- GENERATED from release/V64.txt. Do not edit it manually.

-- >>> api_endpoints/pbu/get_pbu_detailed_current_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_detailed_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.current01
                    WHEN 2  THEN bdd.current02
                    WHEN 3  THEN bdd.current03
                    WHEN 4  THEN bdd.current04
                    WHEN 5  THEN bdd.current05
                    WHEN 6  THEN bdd.current06
                    WHEN 7  THEN bdd.current07
                    WHEN 8  THEN bdd.current08
                    WHEN 9  THEN bdd.current09
                    WHEN 10 THEN bdd.current10
                    WHEN 11 THEN bdd.current11
                    WHEN 12 THEN bdd.current12
                    WHEN 13 THEN bdd.current13
                    WHEN 14 THEN bdd.current14
                    WHEN 15 THEN bdd.current15
                    WHEN 16 THEN bdd.current16
                    WHEN 17 THEN bdd.current17
                    WHEN 18 THEN bdd.current18
                    WHEN 19 THEN bdd.current19
                    WHEN 20 THEN bdd.current20
                    WHEN 21 THEN bdd.current21
                    WHEN 22 THEN bdd.current22
                    WHEN 23 THEN bdd.current23
                    WHEN 24 THEN bdd.current24
                    WHEN 25 THEN bdd.current25
                    WHEN 26 THEN bdd.current26
                    WHEN 27 THEN bdd.current27
                    WHEN 28 THEN bdd.current28
                END
            )::numeric AS current
        FROM tsdata.current_data_minute_pbu_sensor bdd
		INNER JOIN meta.vw_string s ON bdd.string_id = s.string_id
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;

    ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.current01
                    WHEN 2  THEN bdd.current02
                    WHEN 3  THEN bdd.current03
                    WHEN 4  THEN bdd.current04
                    WHEN 5  THEN bdd.current05
                    WHEN 6  THEN bdd.current06
                    WHEN 7  THEN bdd.current07
                    WHEN 8  THEN bdd.current08
                    WHEN 9  THEN bdd.current09
                    WHEN 10 THEN bdd.current10
                    WHEN 11 THEN bdd.current11
                    WHEN 12 THEN bdd.current12
                    WHEN 13 THEN bdd.current13
                    WHEN 14 THEN bdd.current14
                    WHEN 15 THEN bdd.current15
                    WHEN 16 THEN bdd.current16
                    WHEN 17 THEN bdd.current17
                    WHEN 18 THEN bdd.current18
                    WHEN 19 THEN bdd.current19
                    WHEN 20 THEN bdd.current20
                    WHEN 21 THEN bdd.current21
                    WHEN 22 THEN bdd.current22
                    WHEN 23 THEN bdd.current23
                    WHEN 24 THEN bdd.current24
                    WHEN 25 THEN bdd.current25
                    WHEN 26 THEN bdd.current26
                    WHEN 27 THEN bdd.current27
                    WHEN 28 THEN bdd.current28
                END
            )::numeric AS current
        FROM tsdata.current_data_hourly_pbu_sensor bdd
		INNER JOIN meta.vw_string s ON bdd.string_id = s.string_id
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;

    ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.current01
                    WHEN 2  THEN bdd.current02
                    WHEN 3  THEN bdd.current03
                    WHEN 4  THEN bdd.current04
                    WHEN 5  THEN bdd.current05
                    WHEN 6  THEN bdd.current06
                    WHEN 7  THEN bdd.current07
                    WHEN 8  THEN bdd.current08
                    WHEN 9  THEN bdd.current09
                    WHEN 10 THEN bdd.current10
                    WHEN 11 THEN bdd.current11
                    WHEN 12 THEN bdd.current12
                    WHEN 13 THEN bdd.current13
                    WHEN 14 THEN bdd.current14
                    WHEN 15 THEN bdd.current15
                    WHEN 16 THEN bdd.current16
                    WHEN 17 THEN bdd.current17
                    WHEN 18 THEN bdd.current18
                    WHEN 19 THEN bdd.current19
                    WHEN 20 THEN bdd.current20
                    WHEN 21 THEN bdd.current21
                    WHEN 22 THEN bdd.current22
                    WHEN 23 THEN bdd.current23
                    WHEN 24 THEN bdd.current24
                    WHEN 25 THEN bdd.current25
                    WHEN 26 THEN bdd.current26
                    WHEN 27 THEN bdd.current27
                    WHEN 28 THEN bdd.current28
                END
            )::numeric AS current
        FROM tsdata.current_data_hourly_pbu_sensor bdd
		INNER JOIN meta.vw_string s ON bdd.string_id = s.string_id
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

    END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_detailed_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
