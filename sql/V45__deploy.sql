-- GENERATED from release/V45.txt. Do not edit it manually.

-- >>> api_endpoints/group/api__get_group_detailed_discharge_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_discharge_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_discharge_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_energy_discharged numeric, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
	
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all strings of a group
	IF in_time_bucket = 'minute' then
 		RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate sum of energy
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, SUM(bdd.energy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_minute bdd  -- Get minute step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	        bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
	
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all strings of a group
	ELSIF in_time_bucket = 'hourly' then
 		RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate sum of energy
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, SUM(bdd.enerygy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_hourly bdd  -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	        bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all strings of a group
 	RETURN QUERY
	-- Combine group name with zero-padded instance number as group name and aggregate sum of energy
	SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, SUM(bdd.enerygy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_hourly bdd   -- Get daily step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	         bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
 END IF;      
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_discharge_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_detailed_power_voltage_current_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_power_voltage_current_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, sum_power numeric, sum_current numeric, calc_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  -- ===== MINUTE =====
  IF in_time_bucket = 'minute' THEN
    RETURN QUERY
    WITH grp AS (
      SELECT gh.l1_group_id, gh.l1_group_name, gh.l1_group_instance, gh.leaf_group_id
      FROM api.get_group_hierarchy(in_group_id, in_system_id) gh
    )
    SELECT
      time_bucket_gapfill('5 minutes', sp.bucket,tz)                                       AS bucket,
      (rtrim(g.l1_group_name,'s') || ' ' || LPAD(g.l1_group_instance::text, 2, '0'))   AS group_name,
      g.l1_group_name::text                                                             AS group_type,
      ROUND(SUM(sp.string_power) / 1000.0, 2)                                           AS sum_power,
      ROUND(SUM(sp.string_current_avg), 2)                                              AS sum_current,
      CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
           ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
      END                                                                               AS calc_voltage
    FROM grp g
    JOIN meta.vw_string st ON st.group_id = g.leaf_group_id
    JOIN tsdata.string_power_minute sp ON sp.string_id = st.string_id
    WHERE 
		sp.bucket BETWEEN  in_start_date AND in_end_date
    GROUP BY time_bucket_gapfill('5 minutes', sp.bucket,tz),
             g.l1_group_name, g.l1_group_instance;

  -- ===== HOURLY =====
  ELSIF in_time_bucket = 'hourly' THEN
    RETURN QUERY
    WITH grp AS (
      SELECT gh.l1_group_id, gh.l1_group_name, gh.l1_group_instance, gh.leaf_group_id
      FROM api.get_group_hierarchy(in_group_id, in_system_id) gh
    )
    SELECT
      time_bucket_gapfill('1 hour', sp.bucket,tz)                                         AS bucket,
      (rtrim(g.l1_group_name,'s') || ' ' || LPAD(g.l1_group_instance::text, 2, '0'))   AS group_name,
      g.l1_group_name::text                                                             AS group_type,
      ROUND(SUM(sp.string_power) / 1000.0, 2)                                           AS sum_power,
      ROUND(SUM(sp.string_current_avg), 2)                                              AS sum_current,
      CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
           ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
      END                                                                               AS calc_voltage
    FROM grp g
    JOIN meta.vw_string st ON st.group_id = g.leaf_group_id
    JOIN tsdata.string_power_hourly sp ON sp.string_id = st.string_id
    WHERE 
		sp.bucket BETWEEN  in_start_date AND in_end_date
    GROUP BY time_bucket_gapfill('1 hour', sp.bucket,tz),
             g.l1_group_name, g.l1_group_instance;

  -- ===== DAILY =====
  ELSE
    RETURN QUERY
    WITH grp AS (
      SELECT gh.l1_group_id, gh.l1_group_name, gh.l1_group_instance, gh.leaf_group_id
      FROM api.get_group_hierarchy(in_group_id, in_system_id) gh
    )
    SELECT
      time_bucket_gapfill('1 day', sp.bucket,tz)                                          AS bucket,
      (rtrim(g.l1_group_name,'s') || ' ' || LPAD(g.l1_group_instance::text, 2, '0'))   AS group_name,
      g.l1_group_name::text                                                             AS group_type,
      ROUND(SUM(sp.string_power) / 1000.0, 2)                                           AS sum_power,
      ROUND(SUM(sp.string_current_avg), 2)                                              AS sum_current,
      CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
           ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
      END                                                                               AS calc_voltage
    FROM grp g
    JOIN meta.vw_string st ON st.group_id = g.leaf_group_id
    JOIN tsdata.string_power_hourly sp ON sp.string_id = st.string_id
    WHERE 
		sp.bucket BETWEEN  in_start_date AND in_end_date
    GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz),
            g.l1_group_name, g.l1_group_instance;
  END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/group/api__get_group_detailed_soc_trend.sql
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

-- >>> api_endpoints/group/api__get_group_detailed_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_temperature_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated tempertaure data for the all strings of a group
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
        	SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),  (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg, 
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd -- Get minute temp data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
	
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated tempertaure data for the all strings of a group
	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
        	SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),  (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg, 
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd -- Get hourly temp data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all strings of a group
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),  (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg, 
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
			FROM tsdata.temperature_data_hourly bdd  -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id )gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
	END IF;
             
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_discharge_trend.sql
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

-- >>> api_endpoints/group/api__get_group_detailed_duration_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 

	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge duration data for the all strings of a group
    IF in_time_bucket = 'minute' then
		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
	

	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge duration data for the all strings of a group
    ELSIF in_time_bucket = 'hourly' then
		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;

ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge duration data for the all strings of a group
 		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND  in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),gh.l1_group_name,gh.l1_group_instance   -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),gh.l1_group_name,gh.l1_group_instance;
END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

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
            tsdata.step__hourly sd  -- Get daily step duration data from Materialized view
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

-- >>> api_endpoints/group/api__get_group_power_voltage_current_trend.sql
DROP FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_power_voltage_current_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, calc_voltage numeric, sum_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('5 minutes', sp.bucket,tz),
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from params p
		join meta.vw_string v on v.system_id = p.system_id
		Join api.get_group_details(p.group_id, p.system_id) gh on v.group_id = gh.leaf_group_id
		join tsdata.string_power_minute sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('5 minutes', sp.bucket,tz)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('5 minutes', sp.bucket,tz);
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket,tz), 
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from params p
		join meta.vw_string v on v.system_id = p.system_id
		Join api.get_group_details(p.group_id, p.system_id) gh on v.group_id = gh.leaf_group_id
		join tsdata.string_power_hourly sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket,tz)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 hour', sp.bucket,tz);
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket,tz), 
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from params p
		join meta.vw_string v on v.system_id = p.system_id
		Join api.get_group_details(p.group_id, p.system_id) gh on v.group_id = gh.leaf_group_id
		join tsdata.string_power_hourly sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 day', sp.bucket,tz);
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_group_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_soc_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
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
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
				
	            
	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz)  -- Group results by time bucket
			ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz)  -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz);
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id  --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz)  -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz);
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_group_temperature_trend(int4, int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_group_temperature_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY
        	SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  ) gh on st.group_id=gh.leaf_group_id --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz)   -- Group results by time bucket
			ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
        	SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  ) gh on st.group_id=gh.leaf_group_id --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz)   -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz);
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id  --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz)   -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz);
	END IF;
             
END;
$function$
;



GRANT ALL ON FUNCTION api.get_group_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/pbu/api__get_pbu_current_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric, min_current numeric, max_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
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

-- >>> api_endpoints/pbu/api__get_pbu_power_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_power_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_power_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_power numeric, min_power numeric, max_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	        SELECT time_bucket_gapfill('5 minutes',vdd.bucket,tz),
 			ROUND((AVG(vdd.voltage_avg[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdd.voltage_min[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdd.voltage_max[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_minute_pbu vdd   -- Get minute voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes',vdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	        SELECT time_bucket_gapfill('1 hour',vdd.bucket,tz),
 			ROUND((AVG(vdd.voltage_avg[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdd.voltage_min[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdd.voltage_max[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_hourly_pbu vdd   -- Get hourly voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',vdd.bucket,tz);  -- Group results by time bucket

	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',vdh.bucket,tz),
 			ROUND((AVG(vdh.voltage_avg[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdh.voltage_min[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdh.voltage_max[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_hourly_pbu vdh    -- Get daily voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdh.string_id and st.string_id = in_string_id
	        WHERE
	            vdh.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day',vdh.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_power_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/pbu/api__get_pbu_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),
			ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_hourly_pbu bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),
			ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_minute_pbu bdd  -- Get minute SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date

	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),
			ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_hourly_pbu bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/pbu/api__get_pbu_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_temperature_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY

	        SELECT time_bucket_gapfill('5 minutes',bdd.bucket,tz), ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_minute_pbu bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id   -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes',bdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY

	        SELECT time_bucket_gapfill('1 hour',bdd.bucket,tz), ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_hourly_pbu bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id   -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',bdd.bucket,tz);  -- Group results by time bucket

	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day',bdd.bucket,tz), ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_hourly_pbu bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 day',bdd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/pbu/api__get_pbu_voltage_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_voltage_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_voltage_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_voltage numeric, min_voltage numeric, max_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	        SELECT time_bucket_gapfill('5 minutes',vdd.bucket,tz), ROUND(AVG(vdd.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdd.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdd.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_minute_pbu vdd   -- Get minute voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes',vdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	        SELECT time_bucket_gapfill('1 hour',vdd.bucket,tz), ROUND(AVG(vdd.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdd.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdd.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_hourly_pbu vdd   -- Get hourly voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',vdd.bucket,tz);  -- Group results by time bucket

	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',vdh.bucket,tz), ROUND(AVG(vdh.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdh.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdh.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_hourly_pbu vdh    -- Get daily voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdh.string_id and st.string_id = in_string_id
	        WHERE
	            vdh.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 day',vdh.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_voltage_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
