-- DROP FUNCTION api.get_group_detailed_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 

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

        (gh.l1_group_name || ' ' || LPAD(gh.l1_group_instance::TEXT,2,'0')) AS group_name,
        gh.l1_group_name AS group_type,

        ROUND(AVG(sc.average_discharge_duration),1) AS avg_discharge_duration

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id
    JOIN api.get_group_hierarchy(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        gh.l1_group_name,
        gh.l1_group_instance

    ORDER BY 1,2;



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

        (gh.l1_group_name || ' ' || LPAD(gh.l1_group_instance::TEXT,2,'0')),
        gh.l1_group_name,

        ROUND(AVG(sc.average_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id
    JOIN api.get_group_hierarchy(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        gh.l1_group_name,
        gh.l1_group_instance

    ORDER BY 1,2;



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

        (gh.l1_group_name || ' ' || LPAD(gh.l1_group_instance::TEXT,2,'0')),
        gh.l1_group_name,

        ROUND(AVG(sc.average_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id
    JOIN api.get_group_hierarchy(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        gh.l1_group_name,
        gh.l1_group_instance

    ORDER BY 1,2;

END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
