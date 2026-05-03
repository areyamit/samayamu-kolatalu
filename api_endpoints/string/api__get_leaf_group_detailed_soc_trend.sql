-- DROP FUNCTION api.get_leaf_group_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_leaf_group_detailed_soc_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    ----------------------------------------------------------------------
    -- MINUTE
    ----------------------------------------------------------------------
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz) AS bucket,
            'String ' || LPAD(st.string_num::text, 2, '0')   AS group_name,
            'String'                                         AS group_type,
            ROUND(AVG(bdd.soc_avg), 1)                       AS avg_soc,
            ROUND(MIN(bdd.soc_min), 1)                       AS min_soc,
            ROUND(MAX(bdd.soc_max), 1)                       AS max_soc
        FROM tsdata.soc_data_minute_avg bdd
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
            'String ' || LPAD(st.string_num::text, 2, '0')   AS group_name,
            'String'                                         AS group_type,
            ROUND(AVG(bdd.soc_avg), 1)                       AS avg_soc,
            ROUND(MIN(bdd.soc_min), 1)                       AS min_soc,
            ROUND(MAX(bdd.soc_max), 1)                       AS max_soc
        FROM tsdata.soc_data_hourly_avg bdd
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
            time_bucket_gapfill('1 day', bdd.bucket, tz)  AS bucket,
            'String ' || LPAD(st.string_num::text, 2, '0')   AS group_name,
            'String'                                         AS group_type,
            ROUND(AVG(bdd.soc_avg), 1)                       AS avg_soc,
            ROUND(MIN(bdd.soc_min), 1)                       AS min_soc,
            ROUND(MAX(bdd.soc_max), 1)                       AS max_soc
        FROM tsdata.soc_data_hourly_avg bdd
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

GRANT ALL ON FUNCTION api.get_leaf_group_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

