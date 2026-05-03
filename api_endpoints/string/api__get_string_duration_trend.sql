-- DROP FUNCTION api.get_string_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_string_duration_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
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
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSIF in_time_bucket = 'hourly' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSE

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;

END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
