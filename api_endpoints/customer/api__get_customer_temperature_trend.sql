DROP FUNCTION IF EXISTS api.get_customer_temperature_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_temperature_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id -- Join to customer view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id -- Join to customer view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket

	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
	        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id  -- Join to customer view and filter on desired customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
