-- DROP FUNCTION api.get_inverter_duration_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_inverter_duration_trend(in_inverter_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		RETURN QUERY
        SELECT
             sd.bucket, round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd
        JOIN api.vw_string str ON sd.string_id = str.string_id
        JOIN api.vw_cube c ON str.cube_id = c.cube_id
        JOIN api.vw_block b ON c.block_id = b.block_id
        JOIN api.vw_inverter i ON b.inverter_id = i.inverter_id
--        JOIN api.vw_system sys ON i.system_id = sys.system_id
       JOIN meta.step_type st ON sd.step_type_id = st.step_type_id
--        JOIN api.vw_customer cust ON sys.customer_id = cust.customer_id
        WHERE st.description = 'discharge' AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date
			AND b.inverter_id = in_inverter_id
         GROUP BY sd.bucket  ; 

ELSE
 	RETURN QUERY
            SELECT
             sd.bucket, round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd
        JOIN api.vw_string str ON sd.string_id = str.string_id
        JOIN api.vw_cube c ON str.cube_id = c.cube_id
        JOIN api.vw_block b ON c.block_id = b.block_id
        JOIN api.vw_inverter i ON b.inverter_id = i.inverter_id
--        JOIN api.vw_system sys ON i.system_id = sys.system_id
       JOIN meta.step_type st ON sd.step_type_id = st.step_type_id
--        JOIN api.vw_customer cust ON sys.customer_id = cust.customer_id
        WHERE st.description = 'discharge' AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date
			AND b.inverter_id = in_inverter_id
         GROUP BY sd.bucket  ; 
END IF;
            END;
$function$
;
