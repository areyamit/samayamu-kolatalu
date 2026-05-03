-- DROP FUNCTION api.get_leaf_group_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_leaf_group_detailed_temperature_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    ----------------------------------------------------------------------
    -- MINUTE (5-minute bucket)
    ----------------------------------------------------------------------
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz) AS bucket,
            'String ' || LPAD(st.string_num::text, 2, '0')   AS group_name,
            'String'                                         AS group_type,
            ROUND(AVG(bdd.temp_avg), 1)                      AS avg_temp,
            ROUND(MIN(bdd.temp_min), 1)                      AS min_temp,
            ROUND(MAX(bdd.temp_max), 1)                      AS max_temp
        FROM tsdata.temperature_data_minute bdd
        JOIN meta.vw_string st
            ON st.string_id = bdd.string_id
        WHERE
               st.system_id = in_system_id
           AND st.group_id  = in_group_id
           AND bdd.bucket  >= in_start_date
           AND bdd.bucket  <  in_end_date
        GROUP BY 1, st.string_num
        ORDER BY 1, st.string_num;

    ----------------------------------------------------------------------
    -- HOURLY
    ----------------------------------------------------------------------
    ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz) AS bucket,
            'String ' || LPAD(st.string_num::text, 2, '0') AS group_name,
            'String'                                       AS group_type,
            ROUND(AVG(bdd.temp_avg), 1)                    AS avg_temp,
            ROUND(MIN(bdd.temp_min), 1)                    AS min_temp,
            ROUND(MAX(bdd.temp_max), 1)                    AS max_temp
        FROM tsdata.temperature_data_hourly bdd
        JOIN meta.vw_string st
            ON st.string_id = bdd.string_id
        WHERE
               st.system_id = in_system_id
           AND st.group_id  = in_group_id
           AND bdd.bucket  >= in_start_date
           AND bdd.bucket  <  in_end_date
        GROUP BY 1, st.string_num
        ORDER BY 1, st.string_num;

    ----------------------------------------------------------------------
    -- DAILY
    ----------------------------------------------------------------------
    ELSE
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz) AS bucket,
            'String ' || LPAD(st.string_num::text, 2, '0') AS group_name,
            'String'                                       AS group_type,
            ROUND(AVG(bdd.temp_avg), 1)                    AS avg_temp,
            ROUND(MIN(bdd.temp_min), 1)                    AS min_temp,
            ROUND(MAX(bdd.temp_max), 1)                    AS max_temp
        FROM tsdata.temperature_data_hourly bdd
        JOIN meta.vw_string st
            ON st.string_id = bdd.string_id
        WHERE
               st.system_id = in_system_id
           AND st.group_id  = in_group_id
           AND bdd.bucket  >= in_start_date
           AND bdd.bucket  <  in_end_date
        GROUP BY 1, st.string_num
        ORDER BY 1, st.string_num;

    END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_leaf_group_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

