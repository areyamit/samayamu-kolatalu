-- GENERATED from release/V49.txt. Do not edit it manually.

-- >>> api_endpoints/string/api__get_leaf_group_detailed_power_voltage_current_trend.sql
-- DROP FUNCTION api.get_leaf_group_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_leaf_group_detailed_power_voltage_current_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, sum_power numeric, sum_current numeric, calc_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    ----------------------------------------------------------------------
    -- MINUTE
    ----------------------------------------------------------------------
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', sp.bucket, tz) AS bucket,
            'String ' || LPAD(v.string_num::text, 2, '0')   AS group_name,
            'String'                                        AS group_type,
            ROUND(SUM(sp.string_power) / 1000.0, 2)         AS sum_power,
            ROUND(SUM(sp.string_current_avg), 2)            AS sum_current,
            CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
                 ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
            END                                             AS calc_voltage
        FROM meta.vw_string v
        JOIN tsdata.string_power_minute sp 
            ON sp.string_id = v.string_id
        WHERE 
            v.system_id = in_system_id AND
            v.group_id  = in_group_id AND
            sp.bucket >= in_start_date AND
            sp.bucket <  in_end_date
        GROUP BY 1, v.string_num
        ORDER BY 1, v.string_num;

    ----------------------------------------------------------------------
    -- HOURLY
    ----------------------------------------------------------------------
    ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', sp.bucket, tz) AS bucket,
            'String ' || LPAD(v.string_num::text, 2, '0')   AS group_name,
            'String'                                        AS group_type,
            ROUND(SUM(sp.string_power) / 1000.0, 2)         AS sum_power,
            ROUND(SUM(sp.string_current_avg), 2)            AS sum_current,
            CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
                 ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
            END                                             AS calc_voltage
        FROM meta.vw_string v
        JOIN tsdata.string_power_hourly sp 
            ON sp.string_id = v.string_id
        WHERE 
            v.system_id = in_system_id AND
            v.group_id  = in_group_id AND
            sp.bucket >= in_start_date AND
            sp.bucket <  in_end_date
        GROUP BY 1, v.string_num
        ORDER BY 1, v.string_num;

    ----------------------------------------------------------------------
    -- DAILY
    ----------------------------------------------------------------------
    ELSE
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', sp.bucket, tz) AS bucket,
            'String ' || LPAD(v.string_num::text, 2, '0')   AS group_name,
            'String'                                        AS group_type,
            ROUND(SUM(sp.string_power) / 1000.0, 2)         AS sum_power,
            ROUND(SUM(sp.string_current_avg), 2)            AS sum_current,
            CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
                 ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
            END                                             AS calc_voltage
        FROM meta.vw_string v
        JOIN tsdata.string_power_hourly sp 
            ON sp.string_id = v.string_id
        WHERE 
            v.system_id = in_system_id AND
            v.group_id  = in_group_id AND
            sp.bucket >= in_start_date AND
            sp.bucket <  in_end_date
        GROUP BY 1, v.string_num
        ORDER BY 1, v.string_num;

    END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_leaf_group_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_leaf_group_detailed_soc_trend.sql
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


-- >>> api_endpoints/string/api__get_leaf_group_detailed_temperature_trend.sql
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

