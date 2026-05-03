DROP FUNCTION IF EXISTS api.get_customer_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_soc_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_minute_avg bdd -- Get minute SOC data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
		JOIN meta.vw_system sys ON st.system_id = sys.system_id   -- Join system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
        WHERE
           bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz) , ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd -- Get daily SOC data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
		JOIN meta.vw_system sys ON st.system_id = sys.system_id   -- Join system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket
	ELSE
	    RETURN QUERY 
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')	
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
			JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join system view  on system id
	        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
	END IF;
            
END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
