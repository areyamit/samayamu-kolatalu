CREATE OR REPLACE FUNCTION tsdata.get_customer_step_summary_by_customer_id(in_customer_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(percent_less_than_4 numeric, percent_between_4_and_6 numeric, percent_between_6_and_10 numeric, percent_greater_than_10 numeric, global_run_time bigint, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
    RETURN QUERY 
     WITH current_cube_step AS (
        SELECT
            s.string_id, s.total_duration, s.avg_duration, s.step_type_id
        FROM
            tsdata.step_daily s
        JOIN api.vw_string str ON s.string_id = str.string_id
        JOIN api.vw_cube c ON str.cube_id = c.cube_id
        JOIN api.vw_block b ON c.block_id = b.block_id
        JOIN api.vw_inverter i ON b.inverter_id = i.inverter_id
        JOIN api.vw_system sys ON i.system_id = sys.system_id and sys.customer_id = in_customer_id
        WHERE
            s.bucket BETWEEN in_start_date AND in_end_date
    ),
    discharging AS (
        SELECT
            string_id,
            round(AVG(avg_duration),1) AS avg_duration
        FROM
            current_cube_step s
        WHERE
            s.step_type_id = 3 -- Discharging step
        GROUP BY
            string_id
    ),
    global_run AS (
        SELECT
            ABS(SUM(total_duration))::bigint AS global_run_time
        FROM
            current_cube_step
    ),
    metrics AS (
        SELECT
            ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
            ROUND(100.0 * SUM(CASE WHEN avg_duration BETWEEN 4 AND 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
            ROUND(100.0 * SUM(CASE WHEN avg_duration BETWEEN 6 AND 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
            ROUND(100.0 * SUM(CASE WHEN avg_duration > 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10,
 			SUM(ABS(avg_duration)) as avg_discharge_duration
        FROM
            discharging
    )
    SELECT
        metrics.percent_less_than_4,
        metrics.percent_between_4_and_6,
        metrics.percent_between_6_and_10,
        metrics.percent_greater_than_10,
        global_run.global_run_time,
		Round(ABS(metrics.avg_discharge_duration),4)
    FROM
        metrics, global_run;
END;
$function$

