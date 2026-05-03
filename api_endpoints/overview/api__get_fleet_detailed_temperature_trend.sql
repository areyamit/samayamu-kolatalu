DROP FUNCTION IF EXISTS api.get_fleet_detailed_temperature_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_temperature_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated temperature data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 

	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_temperature_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;
