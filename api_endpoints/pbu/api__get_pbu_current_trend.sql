DROP FUNCTION IF EXISTS api.get_pbu_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric, min_current numeric, max_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute current data  
	        SELECT time_bucket_gapfill('5 minutes',bdd.bucket,tz), ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_minute_pbu bdd   -- Get minute current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   --filter by date range
	            
	        GROUP BY time_bucket_gapfill('5 minutes',bdd.bucket,tz);   -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly current data  
	        SELECT time_bucket_gapfill('1 hour',bdd.bucket,tz), ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_hourly_pbu bdd   -- Get hourly current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   --filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour',bdd.bucket,tz);   -- Group results by time bucket
	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily current data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',bdd.bucket,tz), ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_hourly_pbu bdd   -- Get daily current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    --filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day',bdd.bucket,tz);    -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
