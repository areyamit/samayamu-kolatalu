DROP FUNCTION IF EXISTS api.get_customer_detailed_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_soc_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_minute_avg bdd   -- Get minute soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id   -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd   -- Get hourly soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id   -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),sys.system_id,sys.system_name;
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	ELSE 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd   -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id    -- Join to system view and filter on desired customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	       GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),sys.system_id,sys.system_name   -- Group by time window and system attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
