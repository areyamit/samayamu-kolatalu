-- DROP FUNCTION api.get_pbu_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, soc numeric)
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
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_minute_pbu_sensor bdd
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
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_hourly_pbu_sensor bdd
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
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;