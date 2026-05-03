DROP FUNCTION api.get_customer_detailed_discharge_trend (int4, date, date, varchar);
DROP FUNCTION api.get_customer_detailed_duration_trend(int4, date, date, varchar);
DROP FUNCTION api.get_customer_detailed_soc_trend(int4, date, date, varchar);
DROP FUNCTION api.get_customer_detailed_temperature_trend(int4, date, date, varchar);
DROP FUNCTION api.get_customer_discharge_trend(int4, date, date, varchar);
DROP FUNCTION api.get_customer_duration_trend(int4, date, date, varchar);
DROP FUNCTION api.get_customer_soc_trend(int4, date, date, varchar);
DROP FUNCTION api.get_customer_temperature_trend(int4, date, date, varchar);
DROP FUNCTION api.get_fleet_charge_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_detailed_charge_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_detailed_discharge_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_detailed_duration_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_detailed_soc_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_detailed_temperature_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_discharge_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_duration_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_runtime_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_soc_trend(date, date, varchar);
DROP FUNCTION api.get_fleet_temperature_trend(date, date, varchar);
DROP FUNCTION api.get_group_detailed_discharge_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_detailed_duration_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_detailed_soc_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_detailed_temperature_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_discharge_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_duration_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_soc_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_group_temperature_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_pbu_current_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_pbu_power_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_pbu_soc_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_pbu_temperature_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_pbu_voltage_trend(int4, int4, date, date, varchar);
DROP FUNCTION api.get_string_current_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_soc_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_detailed_current_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_detailed_power_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_detailed_soc_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_detailed_temperature_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_detailed_voltage_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_discharge_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_duration_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_power_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_temperature_trend(int4, date, date, varchar);
DROP FUNCTION api.get_string_voltage_trend(int4, date, date, varchar);
DROP FUNCTION api.get_system_charge_trend(int4, date, date, varchar);
DROP FUNCTION api.get_system_discharge_trend(int4, date, date, varchar);
DROP FUNCTION api.get_system_duration_trend(int4, date, date, varchar);
DROP FUNCTION api.get_system_soc_trend(int4, date, date, varchar);
DROP FUNCTION api.get_system_temperature_trend(int4, date, date, varchar);


--1. api.get_customer_detailed_discharge_trend
CREATE OR REPLACE FUNCTION api.get_customer_detailed_discharge_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 minute', sd.bucket),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND  sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 minute', sd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 minute', sd.bucket),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', sd.bucket),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND  sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket),sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly'or 'minute')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', sd.bucket),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id -- Get daily step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
			AND  sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 day', sd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', sd.bucket),sys.system_id,sys.system_name;
      END IF;      
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_discharge_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--2. api.get_customer_detailed_duration_trend
CREATE OR REPLACE FUNCTION api.get_customer_detailed_duration_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket),sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('1 minute', sd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 minute', sd.bucket),sys.system_id,sys.system_name;
		 
    ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket),sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 hour', sd.bucket),sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
            SELECT
             time_bucket_gapfill('1 day', sd.bucket),sys.system_id,sys.system_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND  
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND sys.customer_id = in_customer_id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 day', sd.bucket),sys.system_id,sys.system_name;
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_detailed_duration_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--3. api.get_customer_detailed_soc_trend

CREATE OR REPLACE FUNCTION api.get_customer_detailed_soc_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 minute', bdd.bucket),sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_minute_avg bdd   -- Get minute soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id   -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket),sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd   -- Get hourly soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id   -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),sys.system_id,sys.system_name;
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	ELSE 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd   -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id    -- Join to system view and filter on desired customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	       GROUP BY time_bucket_gapfill('1 day', bdd.bucket),sys.system_id,sys.system_name   -- Group by time window and system attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_detailed_soc_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--4. api.get_customer_detailed_temperature_trend

CREATE OR REPLACE FUNCTION api.get_customer_detailed_temperature_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated temperature data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 minute', bdd.bucket),sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems of a customer
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket),sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),sys.system_id,sys.system_name;
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems of a customer
	ELSE
    	RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', bdd.bucket),sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', bdd.bucket),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_temperature_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--5 api.get_customer_discharge_trend

CREATE OR REPLACE FUNCTION api.get_customer_discharge_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step discharge energy data
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 minute', sd.bucket), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 minute', sd.bucket); -- Group results by time bucket
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', sd.bucket), sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket); -- Group results by time bucket
ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
	SELECT time_bucket_gapfill('1 day', sd.bucket), sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to system view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		WHERE 
			sd.bucket between in_start_date AND in_end_date 
			AND  sys.customer_id = in_customer_id
        GROUP BY time_bucket_gapfill('1 day', sd.bucket);  -- Group results by time bucket
      END IF;      
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_discharge_trend(int4, timestamp, timestamp, varchar) TO customer_role;


--6 api.get_customer_duration_trend

CREATE OR REPLACE FUNCTION api.get_customer_duration_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge duration data
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket), AVG(avg_duration) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_minute sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        --JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  --Join to customer view and filter on desired customer id
        WHERE sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by discharge step type
				AND cust.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('1 minute', sd.bucket)  ; -- Group results by time bucket
		 
    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge duration data
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket), AVG(avg_duration) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        --JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  --Join to customer view and filter on desired customer id
        WHERE sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by discharge step type
				AND cust.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket)  ; -- Group results by time bucket

ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
 	RETURN QUERY
        SELECT
             time_bucket_gapfill('1 day', sd.bucket), Round(AVG(avg_duration),2) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd   -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id -- Join to system view on system id
        --JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id   --Join to customer view and filter on desired customer id
        WHERE sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by discharge step type
				AND cust.customer_id = in_customer_id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket)  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_duration_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--7 api.get_customer_soc_trend

CREATE OR REPLACE FUNCTION api.get_customer_soc_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_minute_avg bdd -- Get minute SOC data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
		JOIN meta.vw_system sys ON st.system_id = sys.system_id   -- Join system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
        WHERE
           bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket) , ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd -- Get daily SOC data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
		JOIN meta.vw_system sys ON st.system_id = sys.system_id   -- Join system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket
	ELSE
	    RETURN QUERY 
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')	
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
			JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join system view  on system id
	        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_soc_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--8 api.get_customer_temperature_trend

CREATE OR REPLACE FUNCTION api.get_customer_temperature_trend(in_customer_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id -- Join to customer view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id -- Join to customer view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket

	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
	        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id  -- Join to customer view and filter on desired customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_temperature_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--9 api.get_fleet_charge_trend

CREATE OR REPLACE FUNCTION api.get_fleet_charge_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge 
        SELECT time_bucket_gapfill('1 minute', sd.bucket), sum(CASE WHEN sd.step_type_id=2  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id  -- Get minute step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND  in_end_date      -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 minute', sd.bucket);  -- Group results by time bucket
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge 
        SELECT time_bucket_gapfill('1 hour', sd.bucket), sum(CASE WHEN sd.step_type_id=2  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date     -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket);  -- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily step charge energy data
    	-- (Triggers for any value other than 'hourly')
	 	RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge 
		SELECT time_bucket_gapfill('1 day', sd.bucket), sum(CASE WHEN sd.step_type_id=2  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
	        FROM  meta.vw_string s 
			JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
			WHERE 
				sd.bucket between in_start_date AND in_end_date           -- Filter by date range
	        GROUP BY time_bucket_gapfill('1 day', sd.bucket);  -- Group results by time bucket
      END IF;      
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_charge_trend(timestamp, timestamp, varchar) TO customer_role;

--10 api.get_fleet_detailed_charge_trend

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_charge_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return minute aggregated step charge data for the all systems 
		RETURN QUERY
		SELECT time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
			FROM  meta.vw_string s 
			JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step charge data from Materialized view
			JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
			JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id -- Join to customer view and get customer data
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
			WHERE
				sd.bucket BETWEEN  in_start_date AND in_end_date      -- Filter by date range       
			GROUP BY time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name;

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return hourly aggregated step charge data for the all systems 
		RETURN QUERY
		SELECT time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
			FROM  meta.vw_string s 
			JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step charge data from Materialized view
			JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
			JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id -- Join to customer view and get customer data
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
			WHERE
				sd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range       
			GROUP BY time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name;
	ELSE
		RETURN QUERY
		SELECT time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
			FROM  meta.vw_string s 
			JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step charge data from Materialized view
			JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
			JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  -- Join to customer view and get customer data
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
			WHERE
				sd.bucket BETWEEN  in_start_date AND in_end_date        -- Filter by date range    
			GROUP BY time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name;
		  END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_charge_trend(timestamp, timestamp, varchar) TO customer_role;

--11 api.get_fleet_detailed_discharge_trend

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_discharge_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems 
 	RETURN QUERY
      SELECT time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date       -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name;
   
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems 
 	RETURN QUERY
       SELECT time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date      -- Filter by date range     
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems 
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3   THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date     -- Filter by date range        
        GROUP BY time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name;
      END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_discharge_trend(timestamp, timestamp, varchar) TO customer_role;

--12 api.get_fleet_detailed_duration_trend

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_duration_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems 
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range and discharge step type
         	GROUP BY time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 minute', sd.bucket),cust.customer_id,cust.customer_name;
    ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems 
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range and discharge step type
         	GROUP BY time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 hour', sd.bucket),cust.customer_id,cust.customer_name;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems 
 	RETURN QUERY
            SELECT
             	time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 	
        	WHERE 
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date       -- Filter by date range and discharge step type    
         	GROUP BY time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name    -- Group by time window and customer attributes
			ORDER BY time_bucket_gapfill('1 day', sd.bucket),cust.customer_id,cust.customer_name;
	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_duration_trend(timestamp, timestamp, varchar) TO customer_role;


--13  api.get_fleet_detailed_soc_trend

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_soc_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 minute', bdd.bucket),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(Max(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_minute_avg bdd -- Get minute soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),cust.customer_id,cust.customer_name -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),cust.customer_id,cust.customer_name;
	
	
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(Max(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),cust.customer_id,cust.customer_name -- Group by time window and customer attributes
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),cust.customer_id,cust.customer_name;
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems 
	ELSE 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  	        
			WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range 
	            
	       GROUP BY time_bucket_gapfill('1 day', bdd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket),cust.customer_id,cust.customer_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_soc_trend(timestamp, timestamp, varchar) TO customer_role;

--14 api.get_fleet_detailed_temperature_trend



CREATE OR REPLACE FUNCTION api.get_fleet_detailed_temperature_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN 
	
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated temperature data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 minute', bdd.bucket),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),cust.customer_id,cust.customer_name;
	
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems 
		RETURN QUERY 
        SELECT time_bucket_gapfill('1 hour', bdd.bucket),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),cust.customer_id,cust.customer_name;
	
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems 
    	RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id 

	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket),cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY time_bucket_gapfill('1 day', bdd.bucket),cust.customer_id,cust.customer_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_temperature_trend(timestamp, timestamp, varchar) TO customer_role;

--15 api.get_fleet_discharge_trend




CREATE OR REPLACE FUNCTION api.get_fleet_discharge_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge 
        SELECT time_bucket_gapfill('1 minute', sd.bucket), sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_minute sd on s.string_id=sd.string_id -- Get minute step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date         -- Filter by date range  
        GROUP BY time_bucket_gapfill('1 minute', sd.bucket);  -- Group results by time bucket
	
   
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge 
        SELECT time_bucket_gapfill('1 hour', sd.bucket), sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date         -- Filter by date range  
        GROUP BY time_bucket_gapfill('1 hour', sd.bucket);  -- Group results by time bucket
		
	ELSE
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
 	RETURN QUERY
	--Calculate sum of discharge energy when the  step type is discharge 
	SELECT time_bucket_gapfill('1 day', sd.bucket), sum(CASE WHEN sd.step_type_id=3  THEN sd.enerygy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id -- Get daily step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE 
			sd.bucket between in_start_date AND in_end_date           -- Filter by date range
        GROUP BY time_bucket_gapfill('1 day', sd.bucket);  -- Group results by time bucket
      END IF;      
 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_discharge_trend(timestamp, timestamp, varchar) TO customer_role;

--16  api.get_fleet_duration_trend


CREATE OR REPLACE FUNCTION api.get_fleet_duration_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket), ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_minute sd  -- Get minute step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND in_end_date 
         GROUP BY time_bucket_gapfill('1 minute', sd.bucket)  ; -- Group results by time bucket
		 
    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket), ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND in_end_date 
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket) ; -- Group results by time bucket

ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
         SELECT
             time_bucket_gapfill('1 day', sd.bucket), ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND in_end_date 
         GROUP BY time_bucket_gapfill('1 day', sd.bucket)  ; -- Group results by time bucket
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_duration_trend(timestamp, timestamp, varchar) TO customer_role;

--17  api.get_fleet_runtime_trend



CREATE OR REPLACE FUNCTION api.get_fleet_runtime_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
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
	             time_bucket_gapfill('1 minute', sd.bucket), round(SUM(total_duration),1) AS run_time	
	        FROM
	            tsdata.step_minute sd  -- Get minute step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE  sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	         GROUP BY time_bucket_gapfill('1 minute', sd.bucket) ;  -- Group results by time bucket
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step run time data
	    RETURN QUERY
			--Calculate sum of duration for all systems
	        SELECT
	            time_bucket_gapfill('1 hour', sd.bucket), round(SUM(total_duration),1) AS run_time	
	        FROM
	            tsdata.step_hourly sd  -- Get hourly step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE  sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	         GROUP BY time_bucket_gapfill('1 hour', sd.bucket) ;  -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily step run time data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	 		--Calculate sum of duration for all systems
	        SELECT
	             time_bucket_gapfill('1 day', sd.bucket), round(SUM(total_duration),1) AS run_time	
	        FROM
	            tsdata.step_daily sd -- Get daily step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
	        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE   sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	         GROUP BY time_bucket_gapfill('1 day', sd.bucket); -- Group results by time bucket
	END IF;            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_runtime_trend(timestamp, timestamp, varchar) TO customer_role;

--18 api.get_fleet_soc_trend



CREATE OR REPLACE FUNCTION api.get_fleet_soc_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
    IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY 	 
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd  -- Get minute SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY 	 
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
            
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket
	ELSE
	    RETURN QUERY 
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')	 
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
	END IF;            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_soc_trend(timestamp, timestamp, varchar) TO customer_role;

--19 api.get_fleet_temperature_trend


 
CREATE OR REPLACE FUNCTION api.get_fleet_temperature_trend(in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN  
    IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY
	 
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd   -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket
			
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	 
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd   -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_daily bdd   -- Get daily temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
            
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_temperature_trend(timestamp, timestamp, varchar) TO customer_role;

--20 api.get_group_detailed_discharge_trend



CREATE OR REPLACE FUNCTION api.get_group_detailed_discharge_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_energy_discharged numeric, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
	
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all strings of a group
	IF in_time_bucket = 'minute' then
 		RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate sum of energy
        SELECT time_bucket_gapfill('1 minute', bdd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, SUM(bdd.energy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_minute bdd  -- Get minute step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	        bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
	
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all strings of a group
	ELSIF in_time_bucket = 'hourly' then
 		RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate sum of energy
        SELECT time_bucket_gapfill('1 hour', bdd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, SUM(bdd.enerygy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_hourly bdd  -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	        bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all strings of a group
 	RETURN QUERY
	-- Combine group name with zero-padded instance number as group name and aggregate sum of energy
	SELECT time_bucket_gapfill('1 day', bdd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, SUM(bdd.enerygy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_daily bdd   -- Get daily step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	         bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 day', bdd.bucket),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 day', bdd.bucket),gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
 END IF;      
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_discharge_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;
 
--21 api.get_group_detailed_duration_trend



CREATE OR REPLACE FUNCTION api.get_group_detailed_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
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
             time_bucket_gapfill('1 minute', sd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 minute', sd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 minute', sd.bucket),gh.l1_group_name,gh.l1_group_instance;
	

	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge duration data for the all strings of a group
    ELSIF in_time_bucket = 'hourly' then
		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
			 gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', sd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 hour', sd.bucket),gh.l1_group_name,gh.l1_group_instance;

ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge duration data for the all strings of a group
 		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND  in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', sd.bucket),gh.l1_group_name,gh.l1_group_instance   -- Group by time window and group attributes
	    ORDER BY time_bucket_gapfill('1 hour', sd.bucket),gh.l1_group_name,gh.l1_group_instance;
END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_duration_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--22 api.get_group_detailed_soc_trend



CREATE OR REPLACE FUNCTION api.get_group_detailed_soc_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all strings of a group
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, 
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd  -- Get minute soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),gh.l1_group_name,gh.l1_group_instance;
			
			
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all strings of a group
	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, 
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get hourly soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),gh.l1_group_name,gh.l1_group_instance;
	

	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all strings of a group
	ELSE
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min,
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd   -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 day', bdd.bucket),gh.l1_group_name,gh.l1_group_instance;
	END IF;
            
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_soc_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--23 api.get_group_detailed_temperature_trend



CREATE OR REPLACE FUNCTION api.get_group_detailed_temperature_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated tempertaure data for the all strings of a group
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
        	SELECT time_bucket_gapfill('1 minute', bdd.bucket),  (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg, 
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd -- Get minute temp data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 minute', bdd.bucket),gh.l1_group_name,gh.l1_group_instance;
	
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated tempertaure data for the all strings of a group
	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
        	SELECT time_bucket_gapfill('1 hour', bdd.bucket),  (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg, 
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd -- Get hourly temp data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 hour', bdd.bucket),gh.l1_group_name,gh.l1_group_instance;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all strings of a group
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),  (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg, 
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
			FROM tsdata.temperature_data_daily bdd  -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id )gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket),gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY time_bucket_gapfill('1 day', bdd.bucket),gh.l1_group_name,gh.l1_group_instance;
	END IF;
             
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_temperature_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--24 api.get_group_discharge_trend



CREATE OR REPLACE FUNCTION api.get_group_discharge_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	 	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all strings of a group 
	IF in_time_bucket = 'minute' then
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 minute', bdd.bucket), SUM(bdd.energy_sum) AS total_energy_discharged
        FROM tsdata.step_minute bdd    -- Get minute step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	          bdd.step_type_id=3 AND bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 minute', bdd.bucket)  -- Group by time window 
		ORDER BY time_bucket_gapfill('1 minute', bdd.bucket);
	
 	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all strings of a group 
	ELSIF in_time_bucket = 'hourly' then
 		RETURN QUERY
        SELECT time_bucket_gapfill('1 hour', bdd.bucket), SUM(bdd.enerygy_sum) AS total_energy_discharged
        FROM tsdata.step_hourly bdd    -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group 
	    WHERE
	          bdd.step_type_id=3 AND bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 hour', bdd.bucket)  -- Group by time window 
		ORDER BY time_bucket_gapfill('1 hour', bdd.bucket);
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all strings of a group
 	RETURN QUERY
	SELECT time_bucket_gapfill('1 day', bdd.bucket), SUM(bdd.enerygy_sum) AS total_energy_discharged
        FROM tsdata.step_daily bdd    -- Get daily step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group 
	    WHERE
	          bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	    GROUP BY time_bucket_gapfill('1 day', bdd.bucket)  -- Group by time window 
		ORDER BY time_bucket_gapfill('1 day', bdd.bucket);
 END IF;      
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_discharge_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--25  api.get_group_duration_trend



CREATE OR REPLACE FUNCTION api.get_group_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 

	IF in_time_bucket = 'minute' then
		RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket), round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1	
        FROM
            tsdata.step_minute sd  -- Get minute step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id --join strings with leaf group id 
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by discharge step type
	            
	    GROUP BY time_bucket_gapfill('1 minute', sd.bucket) -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 minute', sd.bucket);
		
    ELSIF in_time_bucket = 'hourly' then
		RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket), round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1	
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id --join strings with leaf group id 
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND  in_end_date -- Filter by discharge step type
	            
	    GROUP BY time_bucket_gapfill('1 hour', sd.bucket) -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 hour', sd.bucket);

	ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
        SELECT
             time_bucket_gapfill('1 day', sd.bucket), round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1	
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id  --join strings with leaf group id 
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by discharge step type
	            
	    GROUP BY time_bucket_gapfill('1 day', sd.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 day', sd.bucket);
END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_duration_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--26 api.get_group_soc_trend


 
CREATE OR REPLACE FUNCTION api.get_group_soc_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd -- Get minute SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket)  -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 minute', bdd.bucket);
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket)  -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 hour', bdd.bucket);
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id  --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket)  -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 day', bdd.bucket);
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_soc_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--27 api.get_group_temperature_trend



CREATE OR REPLACE FUNCTION api.get_group_temperature_trend(in_group_id integer, in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY
        	SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  ) gh on st.group_id=gh.leaf_group_id --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket)   -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 minute', bdd.bucket);

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
        	SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  ) gh on st.group_id=gh.leaf_group_id --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket)   -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 hour', bdd.bucket);
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id  --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND  in_end_date  -- Filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket)   -- Group results by time bucket
			ORDER BY time_bucket_gapfill('1 day', bdd.bucket);
	END IF;
             
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_temperature_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--28  api.get_pbu_current_trend



CREATE OR REPLACE FUNCTION api.get_pbu_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric, min_current numeric, max_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute current data  
	        SELECT time_bucket_gapfill('1 minute',bdd.bucket), ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_minute_pbu bdd   -- Get minute current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   --filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 minute',bdd.bucket);   -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly current data  
	        SELECT time_bucket_gapfill('1 hour',bdd.bucket), ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_hourly_pbu bdd   -- Get hourly current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   --filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 hour',bdd.bucket);   -- Group results by time bucket
	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily current data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',bdd.bucket), ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_daily_pbu bdd   -- Get daily current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date    --filter by date range
	            
	        GROUP BY time_bucket_gapfill('1 day',bdd.bucket);    -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_current_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--29 api.get_pbu_power_trend



CREATE OR REPLACE FUNCTION api.get_pbu_power_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_power numeric, min_power numeric, max_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	        SELECT time_bucket_gapfill('1 minute',vdd.bucket),
 			ROUND((AVG(vdd.voltage_avg[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdd.voltage_min[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdd.voltage_max[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_minute_pbu vdd   -- Get minute voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 minute',vdd.bucket);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	        SELECT time_bucket_gapfill('1 hour',vdd.bucket),
 			ROUND((AVG(vdd.voltage_avg[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdd.voltage_min[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdd.voltage_max[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_hourly_pbu vdd   -- Get hourly voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',vdd.bucket);  -- Group results by time bucket

	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',vdh.bucket),
 			ROUND((AVG(vdh.voltage_avg[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdh.voltage_min[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdh.voltage_max[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_daily_pbu vdh    -- Get daily voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdh.string_id and st.string_id = in_string_id
	        WHERE
	            vdh.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day',vdh.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_power_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--30 api.get_pbu_soc_trend



CREATE OR REPLACE FUNCTION api.get_pbu_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket),
			ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_hourly_pbu bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket

	ELSIF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket),
			ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_minute_pbu bdd  -- Get minute SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date

	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),
			ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_daily_pbu bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_soc_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;


--31 api.get_pbu_temperature_trend


 
CREATE OR REPLACE FUNCTION api.get_pbu_temperature_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY

	        SELECT time_bucket_gapfill('1 minute',bdd.bucket), ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_minute_pbu bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id   -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 minute',bdd.bucket);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY

	        SELECT time_bucket_gapfill('1 hour',bdd.bucket), ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_hourly_pbu bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id   -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',bdd.bucket);  -- Group results by time bucket

	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day',bdd.bucket), ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_daily_pbu bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 day',bdd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_temperature_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--32 api.get_pbu_voltage_trend



CREATE OR REPLACE FUNCTION api.get_pbu_voltage_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_voltage numeric, min_voltage numeric, max_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	        SELECT time_bucket_gapfill('1 minute',vdd.bucket), ROUND(AVG(vdd.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdd.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdd.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_minute_pbu vdd   -- Get minute voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 minute',vdd.bucket);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	        SELECT time_bucket_gapfill('1 hour',vdd.bucket), ROUND(AVG(vdd.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdd.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdd.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_hourly_pbu vdd   -- Get hourly voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',vdd.bucket);  -- Group results by time bucket

	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',vdh.bucket), ROUND(AVG(vdh.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdh.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdh.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_daily_pbu vdh    -- Get daily voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdh.string_id and st.string_id = in_string_id
	        WHERE
	            vdh.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 day',vdh.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_voltage_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

--33 api.get_string_current_trend


CREATE OR REPLACE FUNCTION api.get_string_current_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN


	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 minute', sph.bucket),ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 minute', sph.bucket);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket),ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT  time_bucket_gapfill('1 day', spd.bucket),ROUND(AVG(spd.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date   --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_current_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--34  api.get_string_soc_trend



CREATE OR REPLACE FUNCTION api.get_string_soc_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket) AS bucket,
 			ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket
    END IF;
	IF in_time_bucket = 'minute' then
	RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated hourly soc data

	        SELECT time_bucket_gapfill('1 minute', bdd.bucket) AS bucket,
			ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket) AS bucket,
		 	ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_soc_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--35 api.get_string_detailed_current_trend



CREATE OR REPLACE FUNCTION api.get_string_detailed_current_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	time_bucket_gapfill('1 minute', dph.bucket),
    	sp.pbuname,
		sp.pbu_position,
		-- Average current measurement for the string
	    Round(AVG(dph.string_current_avg),1) as current_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_minute_pbu dph
    ON sp.string_id = dph.string_id
    WHERE dph.bucket between in_start_date and  in_end_date 
    GROUP BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname;




	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	time_bucket_gapfill('1 hour', dph.bucket),
    	sp.pbuname,
		sp.pbu_position,
		-- Average current measurement for the string
	    Round(AVG(dph.string_current_avg),1) as current_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_hourly_pbu dph
    ON sp.string_id = dph.string_id
    WHERE dph.bucket between in_start_date and in_end_date 
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with
		strings_with_pbu as (
		-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,  -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)  -- Generate 28 PBU positions per string
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 day', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Average current measurement for the string
	    Round(AVG(dp.string_current_avg),1) as current_value
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.voltage_data_daily_pbu dp
	    ON sp.string_id = dp.string_id
	    WHERE dp.bucket between in_start_date and in_end_date 
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_current_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--36 api.get_string_detailed_power_trend



CREATE OR REPLACE FUNCTION api.get_string_detailed_power_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	time_bucket_gapfill('1 minute', dph.bucket),
    	sp.pbuname,
		sp.pbu_position,
		 -- Calculate power as (voltage * current) per PBU
	    Round((AVG(dph.voltage_avg[sp.soc_index]*dph.string_current_avg)/1000),1) as power_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_minute_pbu dph
    ON sp.string_id = dph.string_id
    where dph.bucket between in_start_date and in_end_date
    GROUP BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname;

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	time_bucket_gapfill('1 hour', dph.bucket),
    	sp.pbuname,
		sp.pbu_position,
		 -- Calculate power as (voltage * current) per PBU
	    Round((AVG(dph.voltage_avg[sp.soc_index]*dph.string_current_avg)/1000),1) as power_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_hourly_pbu dph
    ON sp.string_id = dph.string_id
    where dph.bucket between in_start_date and in_end_date 
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with
		strings_with_pbu as (
		-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,  -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)  -- Generate 28 PBU positions per string
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 day', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Calculate power as (voltage * current) per PBU
	    Round((AVG(dp.voltage_avg[sp.soc_index]*dp.string_current_avg)/1000),1) as power_value
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.voltage_data_daily_pbu dp
	    ON sp.string_id = dp.string_id
	    where dp.bucket between in_start_date and in_end_date 
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname;

     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_detailed_power_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--37 api.get_string_detailed_soc_trend



CREATE OR REPLACE FUNCTION api.get_string_detailed_soc_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_soc numeric, max_soc numeric, min_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,   -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
)
SELECT
    time_bucket_gapfill('1 minute', dph.bucket),
    sp.pbuname,
	sp.pbu_position,
	-- Access soc array by PBU position index, average across period
    Round(AVG(dph.soc_avg[sp.soc_index]),1) as soc_avg,
	-- Access soc array by PBU position index, maximum across period
	Round(MIN(dph.soc_max[sp.soc_index]),1)  as soc_max,
	-- Access soc array by PBU position index, minimum across period
	Round(MAX(dph.soc_min[sp.soc_index]),1)  as soc_min
FROM
    strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.soc_data_minute_pbu dph
    ON sp.string_id = dph.string_id --filter by string id
    where dph.bucket between in_start_date and in_end_date  --filter by date range
    GROUP BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname;

	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	RETURN QUERY
	with 
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,   -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
)
SELECT
    time_bucket_gapfill('1 hour', dph.bucket),
    sp.pbuname,
	sp.pbu_position,
	-- Access soc array by PBU position index, average across period
    Round(AVG(dph.soc_avg[sp.soc_index]),1) as soc_avg,
	-- Access soc array by PBU position index, maximum across period
	Round(MIN(dph.soc_max[sp.soc_index]),1)  as soc_max,
	-- Access soc array by PBU position index, minimum across period
	Round(MAX(dph.soc_min[sp.soc_index]),1)  as soc_min
FROM
    strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.soc_data_hourly_pbu dph
    ON sp.string_id = dph.string_id --filter by string id
    where dph.bucket between in_start_date and  in_end_date   --filter by date range
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with 
		strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,   -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 day', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Access soc array by PBU position index, average across period
	    Round(AVG(dp.soc_avg[sp.soc_index]),1) as soc_value,
		-- Access soc array by PBU position index, maximum across period
		Round(MIN(dp.soc_max[sp.soc_index]),1)  as soc_max,
		-- Access soc array by PBU position index, minimum across period
		Round(MAX(dp.soc_min[sp.soc_index]),1)  as soc_min
		
	 
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.soc_data_daily_pbu dp --
	    ON sp.string_id = dp.string_id  --filter by string id
	    where dp.bucket between in_start_date and  in_end_date    --filter by date range
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname;
    	        
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_soc_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--38 api.get_string_detailed_temperature_trend



CREATE OR REPLACE FUNCTION api.get_string_detailed_temperature_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_temp numeric, max_temp numeric, min_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	       	with
		strings_with_pbu as (
			-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index, -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 minute', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Access temp array by PBU position index, average across period
	    Round(AVG(dp.temp_avg[sp.soc_index]),1) as avg_tmp,
		-- Access temp array by PBU position index, maximum across period
	    Round(MAX(dp.temp_max[sp.soc_index]),1)  as max_tmp,
		-- Access temp array by PBU position index, minimum across period
	    Round(MIN(dp.temp_min[sp.soc_index]),1)  as min_tmp
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.temperature_data_minute_pbu dp
	    ON sp.string_id = dp.string_id   --filter by string id
	    where dp.bucket between in_start_date and in_end_date    --filter by date range
	    GROUP BY time_bucket_gapfill('1 minute', dp.bucket),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 minute', dp.bucket),sp.pbu_position,pbuname;

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	       	with
		strings_with_pbu as (
			-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index, -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 hour', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Access temp array by PBU position index, average across period
	    Round(AVG(dp.temp_avg[sp.soc_index]),1) as avg_tmp,
		-- Access temp array by PBU position index, maximum across period
	    Round(MAX(dp.temp_max[sp.soc_index]),1)  as max_tmp,
		-- Access temp array by PBU position index, minimum across period
	    Round(MIN(dp.temp_min[sp.soc_index]),1)  as min_tmp
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.temperature_data_minute_pbu dp
	    ON sp.string_id = dp.string_id   --filter by string id
	    where dp.bucket between in_start_date and in_end_date    --filter by date range
	    GROUP BY time_bucket_gapfill('1 hour', dp.bucket),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 hour', dp.bucket),sp.pbu_position,pbuname;

	-- (Triggers for any value other than 'hourly')
	ELSE
	    RETURN QUERY
	      	with
		strings_with_pbu as (
			-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,  -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,  -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 day', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Access temp array by PBU position index, average across period
	     Round(AVG(dp.temp_avg[sp.soc_index]),1) as avg_tmp,
		-- Access temp array by PBU position index, maximum across period
	    Round(MAX(dp.temp_max[sp.soc_index]),1)  as max_tmp,
		-- Access temp array by PBU position index, minimum across period
	    Round(MIN(dp.temp_min[sp.soc_index]),1)  as min_tmp
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.temperature_data_daily_pbu dp
	    ON sp.string_id = dp.string_id   --filter by string id
	    where dp.bucket between in_start_date and in_end_date    --filter by date range
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname   -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname;
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_detailed_temperature_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--39 api.get_string_detailed_voltage_trend



CREATE OR REPLACE FUNCTION api.get_string_detailed_voltage_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, sum_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	time_bucket_gapfill('1 minute', dph.bucket),
    	sp.pbuname,
		sp.pbu_position,
		-- Access voltage array by PBU position index, average across period
     	Round(AVG(dph.voltage_avg[sp.soc_index]),1) as voltage_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_minute_pbu dph
    ON sp.string_id = dph.string_id
    WHERE dph.bucket between in_start_date and in_end_date 
    GROUP BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 minute', dph.bucket),sp.pbu_position,sp.pbuname;


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	time_bucket_gapfill('1 hour', dph.bucket),
    	sp.pbuname,
		sp.pbu_position,
		-- Access voltage array by PBU position index, average across period
     	Round(AVG(dph.voltage_avg[sp.soc_index]),1) as voltage_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_hourly_pbu dph
    ON sp.string_id = dph.string_id
    WHERE dph.bucket between in_start_date and in_end_date 
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket),sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with
		strings_with_pbu as (
		-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,  -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)  -- Generate 28 PBU positions per string
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 day', dp.bucket),
	    sp.pbuname,
		sp.pbu_position,
		-- Access voltage array by PBU position index, average across period
	     Round(AVG(dp.voltage_avg[sp.soc_index]),1) as voltage_value
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.voltage_data_daily_pbu dp
	    ON sp.string_id = dp.string_id
	    WHERE dp.bucket between in_start_date and in_end_date 
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket),sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_voltage_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--40  api.get_string_discharge_trend



CREATE OR REPLACE FUNCTION api.get_string_discharge_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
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
             time_bucket_gapfill('1 minute', sd.bucket), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_minute sd   -- Get minute step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY time_bucket_gapfill('1 minute', sd.bucket)  ;  -- Group results by time bucket


ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage energy data
		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket), round(SUM(enerygy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_hourly sd   -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket)  ;  -- Group results by time bucket

ELSE
		-- Default case: return aggregated daily step dischage energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('1 day', sd.bucket), round(SUM(enerygy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_daily sd   -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND str.string_id = in_string_id   --filter on input string id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket)  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_discharge_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--41 api.get_string_duration_trend



CREATE OR REPLACE FUNCTION api.get_string_duration_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket), round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd   -- Get minute step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE sd.step_type_id  = 3 AND  -- Filter by discharge step type and date range
            sd.bucket BETWEEN  in_start_date AND in_end_date 
			AND str.string_id = in_string_id
         GROUP BY time_bucket_gapfill('1 minute', sd.bucket)  ; -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket), round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd   -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE sd.step_type_id  = 3 AND  -- Filter by discharge step type and date range
            sd.bucket BETWEEN  in_start_date AND in_end_date 
			AND str.string_id = in_string_id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket)  ; -- Group results by time bucket

	ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
        SELECT
             time_bucket_gapfill('1 day', sd.bucket), round(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE sd.step_type_id  = 3 AND -- Filter by discharge step type and date range
            sd.bucket BETWEEN  in_start_date AND in_end_date 
			AND str.string_id = in_string_id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket)  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_duration_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--42 api.get_string_power_trend



CREATE OR REPLACE FUNCTION api.get_string_power_trend(in_string_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 minute', sph.bucket), ROUND((AVG(sph.string_power)/1000),2) AS string_power_sum
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 minute', sph.bucket);  -- Group results by time bucket

	ELSIF  in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket), ROUND((AVG(sph.string_power)/1000),2) AS string_power_sum
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', spd.bucket), ROUND((AVG(spd.string_power)/1000),2) AS string_power_sum
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_power_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--43 api.get_string_temperature_trend



CREATE OR REPLACE FUNCTION api.get_string_temperature_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);  -- Group results by time bucket


	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_temperature_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--44 get_string_voltage_trend



CREATE OR REPLACE FUNCTION api.get_string_voltage_trend(in_string_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 minute', sph.bucket),ROUND(AVG(sph.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 minute', sph.bucket);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket),ROUND(AVG(sph.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', spd.bucket),ROUND(AVG(spd.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_voltage_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--45 api.get_system_charge_trend



CREATE OR REPLACE FUNCTION api.get_system_charge_trend(in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type  charge
        SELECT time_bucket_gapfill('1 minute', sd.bucket),
		sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM tsdata.step_minute sd -- Get minute step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

        GROUP BY time_bucket_gapfill('1 minute', sd.bucket); -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type  charge
        SELECT time_bucket_gapfill('1 hour', sd.bucket),
		sum(CASE WHEN sd.step_type_id=2 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM tsdata.step_hourly sd -- Get hourly step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

        GROUP BY time_bucket_gapfill('1 hour', sd.bucket); -- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily step charge energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type charge
		SELECT time_bucket_gapfill('1 day', sd.bucket),
		sum(CASE WHEN sd.step_type_id=2 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM tsdata.step_daily sd -- Get daily step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

        GROUP BY time_bucket_gapfill('1 day', sd.bucket); -- Group results by time bucket
      END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_charge_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--46  api.get_system_discharge_trend



CREATE OR REPLACE FUNCTION api.get_system_discharge_trend(in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT time_bucket_gapfill('1 minute', sd.bucket), sum(CASE WHEN sd.step_type_id=3 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM tsdata.step_minute sd -- Get minute step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

        GROUP BY time_bucket_gapfill('1 minute', sd.bucket); -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT time_bucket_gapfill('1 hour', sd.bucket), sum(CASE WHEN sd.step_type_id=3 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM tsdata.step_hourly sd -- Get hourly step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range

        GROUP BY time_bucket_gapfill('1 hour', sd.bucket); -- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
		SELECT time_bucket_gapfill('1 day', sd.bucket), sum(CASE WHEN sd.step_type_id=3 THEN sd.enerygy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM tsdata.step_daily sd -- Get daily step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

        GROUP BY time_bucket_gapfill('1 day', sd.bucket); -- Group results by time bucket
      END IF;      
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_discharge_trend(int4, timestamp, timestamp, varchar) TO customer_role;


--47 api.get_system_duration_trend



CREATE OR REPLACE FUNCTION api.get_system_duration_trend(in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             time_bucket_gapfill('1 minute', sd.bucket), round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
		--	JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
		WHERE sd.step_type_id=3  and sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by discharge step type
         GROUP BY time_bucket_gapfill('1 minute', sd.bucket)  ; -- Group results by time bucket

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket), round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
		--	JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
		WHERE sd.step_type_id=3  and sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by discharge step type
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket)  ; -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             time_bucket_gapfill('1 day', sd.bucket), round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
		WHERE sd.step_type_id=3 and sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by discharge step type
         GROUP BY time_bucket_gapfill('1 day', sd.bucket)  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_duration_trend(int4, timestamp, timestamp, varchar) TO customer_role;

--48  api.get_system_soc_trend



CREATE OR REPLACE FUNCTION api.get_system_soc_trend(in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	    RETURN QUERY
			--Calculate average,Minimum and maximum SOC rounded to 1
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd -- Get minute SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket);-- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
			--Calculate average,Minimum and maximum SOC rounded to 1
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket);-- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
			--Calculate average,Minimum and maximum soc rounded to 1
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id   -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);-- Group results by time bucket
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_soc_trend(int4, timestamp, timestamp, varchar) TO customer_role;


--49 



CREATE OR REPLACE FUNCTION api.get_system_temperature_trend(in_system_id integer, in_start_date timestamp, in_end_date timestamp, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute temperature data
	    RETURN QUERY
			--Calculate average,Minimum and maximum temperature rounded to 1
        	SELECT time_bucket_gapfill('1 minute', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 minute', bdd.bucket); -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
			--Calculate average,Minimum and maximum temperature rounded to 1
        	SELECT time_bucket_gapfill('1 hour', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket); -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
			--Calculate average,Minimum and maximum temperature rounded to 1
	        SELECT time_bucket_gapfill('1 day', bdd.bucket), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket);-- Group results by time bucket
	END IF;
             
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_temperature_trend(int4, timestamp, timestamp, varchar) TO customer_role;