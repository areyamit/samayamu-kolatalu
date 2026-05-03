DROP FUNCTION IF EXISTS api.get_fleet_detailed_discharge_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_discharge_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems 
 	RETURN QUERY
      SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date       -- Filter by date range     
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name;
   
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems 
 	RETURN QUERY
       SELECT time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date      -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems 
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3   THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date     -- Filter by date range        
        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name;
      END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_discharge_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;
