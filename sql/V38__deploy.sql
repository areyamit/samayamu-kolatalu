-- GENERATED from release/V38.txt. Do not edit it manually.

-- >>> api_endpoints/group/api__get_group_discharge_trend.sql
-- DROP FUNCTION api.get_group_discharge_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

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
        FROM tsdata.step_daily bdd    -- Get daily step discharge data from Materialized view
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

-- >>> api_endpoints/customer/api__get_customer_discharge_trend.sql
-- DROP FUNCTION api.get_customer_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_discharge_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step discharge energy data
 		RETURN QUERY
        SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz); -- Group results by time bucket
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz); -- Group results by time bucket
ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to system view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz);  -- Group results by time bucket
      END IF;      
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_discharge_trend.sql
-- DROP FUNCTION api.get_string_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_string_discharge_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sum_discharge_energy numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage energy data
		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_minute sd   -- Get minute step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz)  ;  -- Group results by time bucket


ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage energy data
		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_hourly sd   -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz)  ;  -- Group results by time bucket

ELSE
		-- Default case: return aggregated daily step dischage energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('1 day', sd.bucket,tz), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_daily sd   -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND str.string_id = in_string_id   --filter on input string id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz)  ; -- Group results by time bucket
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
