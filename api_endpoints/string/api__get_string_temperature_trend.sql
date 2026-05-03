DROP FUNCTION IF EXISTS api.get_string_temperature_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_temperature_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket


	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
