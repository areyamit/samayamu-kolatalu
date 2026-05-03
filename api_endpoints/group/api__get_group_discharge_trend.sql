DROP FUNCTION api.get_group_discharge_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_discharge_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	 	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all strings of a group 
	IF in_time_bucket = 'minute' then
 		RETURN QUERY
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), SUM(bdd.energy_sum) AS total_energy_discharged
        FROM tsdata.step_minute bdd    -- Get minute step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	          bdd.step_type_id=3 AND bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz)  -- Group by time window 
		ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);
	
 	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all strings of a group 
	ELSIF in_time_bucket = 'hourly' then
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), SUM(bdd.energy_sum) AS total_energy_discharged
        FROM tsdata.step_hourly bdd    -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	          bdd.step_type_id=3 AND bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz)  -- Group by time window 
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz);
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all strings of a group
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', bdd.bucket, tz), SUM(bdd.energy_sum) AS total_energy_discharged
        FROM tsdata.step_hourly bdd    -- Get daily step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group 
	    WHERE
	          bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz)  -- Group by time window 
		ORDER BY time_bucket_gapfill('1 day', bdd.bucket, tz);
 END IF;      
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_discharge_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
