DROP FUNCTION IF EXISTS api.get_group_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_soc_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all strings of a group
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, 
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd  -- Get minute soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
			
			
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all strings of a group
	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, 
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get hourly soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
	

	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all strings of a group
	ELSE
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),(rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min,
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd   -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
