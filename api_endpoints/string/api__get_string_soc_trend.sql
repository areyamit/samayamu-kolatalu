DROP FUNCTION IF EXISTS api.get_string_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_soc_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz) AS bucket,
 			ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'minute' then
	RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated hourly soc data

	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz) AS bucket,
			ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz) AS bucket,
		 	ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
