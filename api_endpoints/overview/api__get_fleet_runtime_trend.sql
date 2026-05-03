-- DROP FUNCTION api.get_fleet_runtime_trend(timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_fleet_runtime_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_discharge_run_time numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    IF in_time_bucket = 'minute' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '5 minutes',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(SUM(sc.total_charge_duration + sc.total_discharge_duration),1) AS total_discharge_run_time
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSIF in_time_bucket = 'hourly' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 hour',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(SUM(sc.total_charge_duration + sc.total_discharge_duration),1) AS total_discharge_run_time
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSE

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 day',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(SUM(sc.total_charge_duration + sc.total_discharge_duration),1) AS total_discharge_run_time
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_runtime_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;
