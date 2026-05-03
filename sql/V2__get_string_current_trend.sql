CREATE OR REPLACE FUNCTION api.get_string_current_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
RETURNS TABLE(bucket timestamp with time zone, avg_current numeric)
LANGUAGE plpgsql
AS $function$
BEGIN
 
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT sph.bucket,ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND ( in_end_date + INTERVAL '1 days' ) --filter by date range
	            
	        GROUP BY sph.bucket;  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT  spd.bucket,ROUND(AVG(spd.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND ( in_end_date + INTERVAL '1 days' )  --filter by date range
	            
	        GROUP BY spd.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;
