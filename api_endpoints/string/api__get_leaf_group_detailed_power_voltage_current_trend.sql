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
        JOIN tsdata.string_power_5minute sp 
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
