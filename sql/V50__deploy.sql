-- GENERATED from release/V50.txt. Do not edit it manually.

-- >>> api_endpoints/group/api__get_group_duration_trend.sql
DROP FUNCTION IF EXISTS api.get_group_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 

	IF in_time_bucket = 'minute' then
		RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz), round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1	
        FROM
            tsdata.step_minute sd  -- Get minute step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id --join strings with leaf group id 
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by discharge step type
	            
	    GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz) -- Group results by time bucket
		ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz);
		
    ELSIF in_time_bucket = 'hourly' then
		RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz), round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1	
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id --join strings with leaf group id 
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND  in_end_date -- Filter by discharge step type
	            
	    GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz) -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz);

	ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
        SELECT
             time_bucket_gapfill('1 day', sd.bucket,tz), round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1	
        FROM
            tsdata.step_hourly sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id  --join strings with leaf group id 
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by discharge step type
	            
	    GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz);
END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
