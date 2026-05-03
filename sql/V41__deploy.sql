-- GENERATED from release/V41.txt. Do not edit it manually.

-- >>> api_endpoints/customer/api__get_customer_detailed_discharge_trend.sql
drop function if exists get_customer_detailed_discharge_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_discharge_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND  sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND  sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly'or 'minute')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id -- Get daily step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
			AND  sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name;
      END IF;      
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_detailed_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/customer/api__get_customer_detailed_duration_trend.sql
DROP FUNCTION IF EXISTS api.get_customer_detailed_duration_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_duration_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name;
		 
    ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
            SELECT
             time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND  
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND sys.customer_id = in_customer_id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name;
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_detailed_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/customer/api__get_customer_detailed_power_voltage_current_trend.sql
drop function if exists api.get_customer_detailed_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_power_voltage_current_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, calc_voltage numeric, sum_power numeric, sum_current numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems of a customer
		RETURN QUERY 
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('5 minutes', sp.bucket,tz),
			sys.system_id,
			sys.system_name, 
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current
		FROM params p
		JOIN meta.vw_system sys ON sys.customer_id = p.customer_id    -- Join to system view and filter on desired customer id
		join meta.vw_string st on st.system_id = sys.system_id 
		join tsdata.string_power_minute sp on sp.string_id = st.string_id  -- Get minute soc data from Materialized view
		WHERE
			sp.bucket BETWEEN  p.start_date AND p.end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('5 minutes', sp.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('5 minutes', sp.bucket,tz),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY 
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket,tz),
			sys.system_id,
			sys.system_name, 
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current
		FROM params p
		JOIN meta.vw_system sys ON sys.customer_id = p.customer_id    -- Join to system view and filter on desired customer id
		join meta.vw_string st on st.system_id = sys.system_id 
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id  -- Get minute soc data from Materialized view
		WHERE
			sp.bucket BETWEEN  p.start_date AND p.end_date   -- Filter by date range
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', sp.bucket,tz),sys.system_id,sys.system_name;
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	ELSE 
		RETURN QUERY 
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket,tz),
			sys.system_id,
			sys.system_name, 
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current
		FROM params p
		JOIN meta.vw_system sys ON sys.customer_id = p.customer_id    -- Join to system view and filter on desired customer id
		join meta.vw_string st on st.system_id = sys.system_id 
		join tsdata.string_power_daily sp on sp.string_id = st.string_id  -- Get minute soc data from Materialized view
		WHERE
			sp.bucket BETWEEN  p.start_date AND p.end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', sp.bucket,tz),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/customer/api__get_customer_detailed_temperature_trend.sql
-- DROP FUNCTION api.get_customer_detailed_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_temperature_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated temperature data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),sys.system_id,sys.system_name;
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems of a customer
	ELSE
    	RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/customer/api__get_customer_power_voltage_current_trend.sql
drop function if exists api.get_customer_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_power_voltage_current_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, calc_voltage numeric, sum_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('5 minutes', sp.bucket,tz) bucket,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round((sum(sp.string_power) / sum(sp.string_current_avg)),2))
			end as calc_voltage,
			ROUND(sum(sp.string_current_avg)/1000,2) AS sum_current,
			ROUND(sum(sp.string_power),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('5 minutes', sp.bucket,tz);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket,tz) bucket, 
			abs(case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round((sum(sp.string_power) / sum(sp.string_current_avg)),2))
			end) as calc_voltage,
			ROUND(sum(sp.string_current_avg)/1000,2) AS sum_current,
			ROUND(sum(sp.string_power),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 hour', sp.bucket,tz);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket,tz) bucket, 
			abs(case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round((sum(sp.string_power) / sum(sp.string_current_avg)),2))
			end) as calc_voltage,
			ROUND(sum(sp.string_current_avg)/1000,2) AS sum_current,
			ROUND(sum(sp.string_power),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_daily sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 day', sp.bucket,tz);
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_detailed_discharge_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_discharge_trend(int4, int4, timestamp, timestamp, varchar, bpchar);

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
        FROM tsdata.step_daily bdd   -- Get daily step discharge data from Materialized view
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

-- >>> api_endpoints/group/api__get_group_detailed_duration_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_duration_trend(int4, int4, timestamp, timestamp, varchar, bpchar);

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
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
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

-- >>> api_endpoints/group/api__get_group_power_voltage_current_trend.sql
-- DROP FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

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
		join tsdata.string_power_daily sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 day', sp.bucket,tz);
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_charge_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_charge_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_charge_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge 
        SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=2  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND  in_end_date      -- Filter by date range     
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz);  -- Group results by time bucket
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge 
        SELECT time_bucket_gapfill('1 hour', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=2  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date     -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz);  -- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily step charge energy data
    	-- (Triggers for any value other than 'hourly')
	 	RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge 
		SELECT time_bucket_gapfill('1 day', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=2  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
	        FROM  meta.vw_string s 
			JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
			WHERE 
				sd.bucket between in_start_date AND in_end_date           -- Filter by date range
	        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz);  -- Group results by time bucket
      END IF;      
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_charge_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_detailed_charge_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_detailed_charge_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_charge_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return minute aggregated step charge data for the all systems 
		RETURN QUERY
		SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
			FROM  meta.vw_string s 
			JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step charge data from Materialized view
			JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
			JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id -- Join to customer view and get customer data
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
			WHERE
				sd.bucket BETWEEN  in_start_date AND in_end_date      -- Filter by date range       
			GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name;

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return hourly aggregated step charge data for the all systems 
		RETURN QUERY
		SELECT time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
			FROM  meta.vw_string s 
			JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step charge data from Materialized view
			JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
			JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id -- Join to customer view and get customer data
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
			WHERE
				sd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range       
			GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name;
	ELSE
		RETURN QUERY
		SELECT time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
			FROM  meta.vw_string s 
			JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step charge data from Materialized view
			JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
			JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  -- Join to customer view and get customer data
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
			WHERE
				sd.bucket BETWEEN  in_start_date AND in_end_date        -- Filter by date range    
			GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name;
		  END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_charge_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;


-- >>> api_endpoints/overview/api__get_fleet_detailed_discharge_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_detailed_discharge_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_discharge_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems 
 	RETURN QUERY
      SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date       -- Filter by date range     
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name;
   
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems 
 	RETURN QUERY
       SELECT time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date      -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems 
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3   THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date     -- Filter by date range        
        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name;
      END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_discharge_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_detailed_duration_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_detailed_duration_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_duration_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems 
		RETURN QUERY
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range and discharge step type
         	GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),cust.customer_id,cust.customer_name;
    ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems 
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range and discharge step type
         	GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),cust.customer_id,cust.customer_name;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems 
 	RETURN QUERY
            SELECT
             	time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date       -- Filter by date range and discharge step type    
         	GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name    -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),cust.customer_id,cust.customer_name;
	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_duration_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_detailed_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_detailed_soc_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_soc_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(Max(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_minute_avg bdd -- Get minute soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	
	
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(Max(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems 
	ELSE 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  	        
			WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range 
	            
	       GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_soc_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_detailed_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_detailed_temperature_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_temperature_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated temperature data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('5 minutes', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 hour', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 

	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket,tz),cust.customer_id,cust.customer_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_temperature_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_discharge_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_discharge_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_discharge_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge 
        SELECT time_bucket_gapfill('5 minutes', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date         -- Filter by date range  
        GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz);  -- Group results by time bucket
	
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge 
        SELECT time_bucket_gapfill('1 hour', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date         -- Filter by date range  
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz);  -- Group results by time bucket
		
	ELSE
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
 	RETURN QUERY
	--Calculate sum of discharge energy when the  step type is discharge 
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id -- Get daily step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date           -- Filter by date range
        GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz);  -- Group results by time bucket
      END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_discharge_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_duration_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_duration_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_duration_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz), ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_minute sd  -- Get minute step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND in_end_date 
         GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz)  ; -- Group results by time bucket
		 
    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz), ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND in_end_date 
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz) ; -- Group results by time bucket

ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
         SELECT
             time_bucket_gapfill('1 day', sd.bucket,tz), ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND in_end_date 
         GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz)  ; -- Group results by time bucket
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_duration_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_runtime_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_runtime_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_runtime_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_discharge_run_time numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step run time data
	    RETURN QUERY
			--Calculate sum of duration for all systems
	        SELECT
	             time_bucket_gapfill('5 minutes', sd.bucket,tz), round(SUM(total_duration),1) AS run_time	
	        FROM
	            tsdata.step_minute sd  -- Get minute step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE  sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	         GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz) ;  -- Group results by time bucket
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step run time data
	    RETURN QUERY
			--Calculate sum of duration for all systems
	        SELECT
	            time_bucket_gapfill('1 hour', sd.bucket,tz), round(SUM(total_duration),1) AS run_time	
	        FROM
	            tsdata.step_hourly sd  -- Get hourly step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE  sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	         GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz) ;  -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily step run time data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	 		--Calculate sum of duration for all systems
	        SELECT
	             time_bucket_gapfill('1 day', sd.bucket,tz), round(SUM(total_duration),1) AS run_time	
	        FROM
	            tsdata.step_daily sd -- Get daily step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
	        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE   sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	         GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz); -- Group results by time bucket
	END IF;            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_runtime_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_soc_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_soc_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
    IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY 	 
	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd  -- Get minute SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY 	 
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket
	ELSE
	    RETURN QUERY 
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')	 
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
	END IF;            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_soc_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_fleet_temperature_trend(timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_fleet_temperature_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN  
    IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY
	 
	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd   -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket
			
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	 
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd   -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_daily bdd   -- Get daily temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_temperature_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;
