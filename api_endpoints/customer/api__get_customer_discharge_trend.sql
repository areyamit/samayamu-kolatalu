-- DROP FUNCTION api.get_customer_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_discharge_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step discharge energy data
 		RETURN QUERY
        SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz); -- Group results by time bucket
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz); -- Group results by time bucket
ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to system view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz);  -- Group results by time bucket
      END IF;      
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
