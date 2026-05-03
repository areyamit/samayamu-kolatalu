DROP FUNCTION IF EXISTS api.get_fleet_detailed_duration_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_duration_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems 
		RETURN QUERY
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range and discharge step type
         	GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name;
    ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems 
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range and discharge step type
         	GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems 
 	RETURN QUERY
            SELECT
             	time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date       -- Filter by date range and discharge step type    
         	GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name    -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name;
	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_duration_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;
