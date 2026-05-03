-- GENERATED from release/V35.txt. Do not edit it manually.

-- >>> api_endpoints/group/api__get_group_detailed_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_soc_trend(int4, int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_soc_trend(in_group_id integer, in_system_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN

	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all strings of a group
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT time_bucket_gapfill('1 minute', bdd.bucket), (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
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
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket), (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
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
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),(rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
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

-- >>> api_endpoints/group/api__get_group_detailed_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_temperature_trend(int4, int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_temperature_trend(in_group_id integer, in_system_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated tempertaure data for the all strings of a group
	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
        	SELECT time_bucket_gapfill('1 minute', bdd.bucket),  (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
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
        	SELECT time_bucket_gapfill('1 hour', bdd.bucket),  (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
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
	        SELECT time_bucket_gapfill('1 day', bdd.bucket),  (rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name, 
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

-- >>> api_endpoints/group/api__get_group_detailed_power_voltage_current_trend.sql
DROP FUNCTION IF EXISTS api.get_group_detailed_power_voltage_current_trend(int4, int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_power_voltage_current_trend(
    in_group_id    integer,
    in_system_id   integer,
    in_start_date  timestamp without time zone,
    in_end_date    timestamp without time zone,
    in_time_bucket character varying
)
RETURNS TABLE(
    bucket               timestamp with time zone,
    group_name           text,
    group_type           text,
    sum_power            numeric,
    sum_current          numeric,
    calc_voltage         numeric
)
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
      time_bucket_gapfill('1 minute', sp.bucket)                                       AS bucket,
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
    WHERE sp.bucket >= in_start_date
      AND sp.bucket <  in_end_date
    GROUP BY time_bucket_gapfill('1 minute', sp.bucket),
             g.l1_group_name, g.l1_group_instance;

  -- ===== HOURLY =====
  ELSIF in_time_bucket = 'hourly' THEN
    RETURN QUERY
    WITH grp AS (
      SELECT gh.l1_group_id, gh.l1_group_name, gh.l1_group_instance, gh.leaf_group_id
      FROM api.get_group_hierarchy(in_group_id, in_system_id) gh
    )
    SELECT
      time_bucket_gapfill('1 hour', sp.bucket)                                         AS bucket,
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
    WHERE sp.bucket >= in_start_date
      AND sp.bucket <  in_end_date
    GROUP BY time_bucket_gapfill('1 hour', sp.bucket),
             g.l1_group_name, g.l1_group_instance;

  -- ===== DAILY =====
  ELSE
    RETURN QUERY
    WITH grp AS (
      SELECT gh.l1_group_id, gh.l1_group_name, gh.l1_group_instance, gh.leaf_group_id
      FROM api.get_group_hierarchy(in_group_id, in_system_id) gh
    )
    SELECT
      time_bucket_gapfill('1 day', sp.bucket)                                          AS bucket,
      (rtrim(g.l1_group_name,'s') || ' ' || LPAD(g.l1_group_instance::text, 2, '0'))   AS group_name,
      g.l1_group_name::text                                                             AS group_type,
      ROUND(SUM(sp.string_power) / 1000.0, 2)                                           AS sum_power,
      ROUND(SUM(sp.string_current_avg), 2)                                              AS sum_current,
      CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
           ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
      END                                                                               AS calc_voltage
    FROM grp g
    JOIN meta.vw_string st ON st.group_id = g.leaf_group_id
    JOIN tsdata.string_power_daily sp ON sp.string_id = st.string_id
    WHERE sp.bucket >= in_start_date
      AND sp.bucket <  in_end_date
    GROUP BY time_bucket_gapfill('1 day', sp.bucket),
            g.l1_group_name, g.l1_group_instance;
  END IF;
END;
$function$;

GRANT ALL ON FUNCTION api.get_group_detailed_power_voltage_current_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;
-- >>> api_endpoints/system/api__get_system_detailed_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_system_detailed_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_soc_trend(in_system_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_id integer, parent_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  -- MINUTE
  IF in_time_bucket = 'minute' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int  AS in_system_id,
        in_start_date::timestamp AS in_start_date,
        in_end_date::timestamp   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 minute', bdd.bucket) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' || lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.soc_avg), 1) AS avg_soc,
      ROUND(MIN(bdd.soc_min), 1) AS min_soc,
      ROUND(MAX(bdd.soc_max), 1) AS max_soc
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.soc_data_minute_avg bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 minute', bdd.bucket),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- HOURLY
  ELSIF in_time_bucket = 'hourly' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int  AS in_system_id,
        in_start_date::timestamp AS in_start_date,
        in_end_date::timestamp   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 hour', bdd.bucket) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' || lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.soc_avg), 1) AS avg_soc,
      ROUND(MIN(bdd.soc_min), 1) AS min_soc,
      ROUND(MAX(bdd.soc_max), 1) AS max_soc
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.soc_data_hourly_avg bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 hour', bdd.bucket),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- DAILY (default)
  ELSE
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int  AS in_system_id,
        in_start_date::timestamp AS in_start_date,
        in_end_date::timestamp   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 day', bdd.bucket) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' || lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.soc_avg), 1) AS avg_soc,
      ROUND(MIN(bdd.soc_min), 1) AS min_soc,
      ROUND(MAX(bdd.soc_max), 1) AS max_soc
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.soc_data_daily_avg bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 day', bdd.bucket),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;
  END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_detailed_soc_trend(int4, timestamp, timestamp, varchar) TO customer_role;

-- >>> api_endpoints/system/api__get_system_detailed_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_system_detailed_temperature_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_temperature_trend(in_system_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_id integer, parent_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  -- MINUTE
  IF in_time_bucket = 'minute' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int        AS in_system_id,
        in_start_date::timestamp AS in_start_date,
        in_end_date::timestamp   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 minute', bdd.bucket) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' ||
       lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.temp_avg), 1) AS avg_temp,
      ROUND(MIN(bdd.temp_min), 1) AS min_temp,
      ROUND(MAX(bdd.temp_max), 1) AS max_temp
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.temperature_data_minute bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 minute', bdd.bucket),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- HOURLY
  ELSIF in_time_bucket = 'hourly' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int        AS in_system_id,
        in_start_date::timestamp AS in_start_date,
        in_end_date::timestamp   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 hour', bdd.bucket) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' ||
       lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.temp_avg), 1) AS avg_temp,
      ROUND(MIN(bdd.temp_min), 1) AS min_temp,
      ROUND(MAX(bdd.temp_max), 1) AS max_temp
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.temperature_data_hourly bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 hour', bdd.bucket),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- DAILY (default)
  ELSE
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int        AS in_system_id,
        in_start_date::timestamp AS in_start_date,
        in_end_date::timestamp   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 day', bdd.bucket) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' ||
       lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.temp_avg), 1) AS avg_temp,
      ROUND(MIN(bdd.temp_min), 1) AS min_temp,
      ROUND(MAX(bdd.temp_max), 1) AS max_temp
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.temperature_data_daily bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 day', bdd.bucket),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;
  END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_detailed_temperature_trend(int4, timestamp, timestamp, varchar) TO customer_role;
-- >>> api_endpoints/customer/api__get_customer_detailed_power_voltage_current_trend.sql
drop function if exists api.get_customer_detailed_power_voltage_current_trend(integer, timestamp, timestamp , character);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_power_voltage_current_trend(in_customer_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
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
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 minute', sp.bucket),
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
			sp.bucket >= p.start_date AND sp.bucket < p.end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 minute', sp.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 minute', sp.bucket),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY 
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket),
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
			sp.bucket >= p.start_date AND sp.bucket < p.end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', sp.bucket),sys.system_id,sys.system_name;
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	ELSE 
		RETURN QUERY 
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket),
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
			sp.bucket >= p.start_date AND sp.bucket < p.end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 day', sp.bucket),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', sp.bucket),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_power_voltage_current_trend(int4, timestamp, timestamp, varchar) TO customer_role;

-- >>> api_endpoints/customer/api__get_customer_power_voltage_current_trend.sql
drop function if exists api.get_customer_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_power_voltage_current_trend(
	in_customer_id integer, 
	in_start_date timestamp without time zone,
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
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
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 minute', sp.bucket) bucket,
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
		group by time_bucket_gapfill('1 minute', sp.bucket);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket) bucket, 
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
		group by time_bucket_gapfill('1 hour', sp.bucket);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket) bucket, 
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
		group by time_bucket_gapfill('1 day', sp.bucket);
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_power_voltage_current_trend(int4, timestamp, timestamp, varchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_power_voltage_current_trend.sql
drop function if exists api.get_group_power_voltage_current_trend(int4, int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_group_power_voltage_current_trend(
	in_group_id integer, 
	in_system_id integer, 
	in_start_date timestamp without time zone, 
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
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
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 minute', sp.bucket),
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
		GROUP BY time_bucket_gapfill('1 minute', sp.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 minute', sp.bucket);
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket), 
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
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 hour', sp.bucket);
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket), 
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
		GROUP BY time_bucket_gapfill('1 day', sp.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 day', sp.bucket);
	END IF;
            
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_power_voltage_current_trend.sql
drop function if exists api.get_string_power_voltage_current_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_string_power_voltage_current_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_power numeric, calc_voltage numeric, sum_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    if in_time_bucket = 'minute' then
    	RETURN QUERY
        WITH params AS (
            SELECT 
                in_string_id::INT as string_id,
                in_start_date::timestamp AS start_date,  -- 🧩 start date
                in_end_date::timestamp AS end_date     -- 🧩 end date
        )
        SELECT 
            sph.bucket, 
            round(sph.string_power/1000,2) AS sum_power,  
            case 
                when cast(sph.string_current_avg as real) = 0.0 then 0.0
                else abs(round((sph.string_power / sph.string_current_avg),2))
            end as calc_voltage,
            round(sph.string_current_avg,2) AS sum_current
        from
            params p
        join tsdata.string_power_minute sph on sph.string_id = p.string_id  -- Get hourly power data from Materialized view
        JOIN meta.vw_string st ON st.string_id = sph.string_id    -- Join with string view and filter on stringid
        WHERE
            sph.bucket >= p.start_date AND sph.bucket < p.end_date; --filter by date range
            
    elseif in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
    	RETURN QUERY
        WITH params AS (
            SELECT 
                in_string_id::INT as string_id,
                in_start_date::timestamp AS start_date,  -- 🧩 start date
                in_end_date::timestamp AS end_date     -- 🧩 end date
        )
        SELECT 
            sph.bucket, 
            round(sph.string_power/1000,2) AS sum_power,  
            case 
                when cast(sph.string_current_avg as real) = 0.0 then 0.0
                else abs(round((sph.string_power / sph.string_current_avg),2))
            end as calc_voltage,
            round(sph.string_current_avg,2) AS sum_current
        from
            params p
        join tsdata.string_power_hourly sph on sph.string_id = p.string_id  -- Get hourly power data from Materialized view
        JOIN meta.vw_string st ON st.string_id = sph.string_id    -- Join with string view and filter on stringid
        WHERE
            sph.bucket >= p.start_date AND sph.bucket < p.end_date; --filter by date range

	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
    	RETURN QUERY
        WITH params AS (
            SELECT 
                in_string_id::INT as string_id,
                in_start_date::timestamp AS start_date,  -- 🧩 start date
                in_end_date::timestamp AS end_date     -- 🧩 end date
        )
        SELECT 
            sph.bucket, 
            round(sph.string_power/1000,2) AS sum_power,  
            case 
                when cast(sph.string_current_avg as real) = 0.0 then 0.0
                else abs(round((sph.string_power / sph.string_current_avg),2))
            end as calc_voltage,
            round(sph.string_current_avg,2) AS sum_current
        from
            params p
        join tsdata.string_power_daily sph on sph.string_id = p.string_id  -- Get hourly power data from Materialized view
        JOIN meta.vw_string st ON st.string_id = sph.string_id    -- Join with string view and filter on stringid
        WHERE
            sph.bucket >= p.start_date AND sph.bucket < p.end_date; --filter by date range
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_power_voltage_current_trend(int4, date, date, varchar) TO customer_role;

-- >>> api_endpoints/system/api__get_system_detailed_power_voltage_current_trend.sql
-- DROP FUNCTION api.get_system_detailed_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

drop function if exists api.get_system_detailed_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_power_voltage_current_trend(in_system_id integer, in_start_date timestamp without time zone, in_end_date timestamp without time zone, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_id integer, parent_name text, sum_power numeric, sum_current numeric, calc_voltage numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems of a customer
		RETURN QUERY 

		with strings_for_level as (
		select
			gd.l1_group_id group_id, 
			gd.l1_group_name group_name, 
			gd.l1_group_instance group_instance_label, 
			gd.leaf_group_id parent_id,
			st.string_id string_id,
			gd.system_id system_id
		from api.get_group_hierarchy(0, in_system_id) AS gd
		join meta.vw_string st on st.group_id = gd.leaf_group_id)
		--select * from strings
		SELECT 
			time_bucket_gapfill('1 minute', sp.bucket) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_minute sp on s.string_id = sp.string_id
		where sp.bucket >= in_start_date AND sp.bucket < in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 minute', sp.bucket), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY 
		with strings_for_level as (
		select
			gd.l1_group_id group_id, 
			gd.l1_group_name group_name, 
			gd.l1_group_instance group_instance_label, 
			gd.leaf_group_id parent_id,
			st.string_id string_id,
			gd.system_id system_id
		from api.get_group_hierarchy(0, in_system_id) AS gd
		join meta.vw_string st on st.group_id = gd.leaf_group_id)
		--select * from strings
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_hourly sp on s.string_id = sp.string_id
		where sp.bucket >= in_start_date AND sp.bucket < in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
	
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	ELSE 
    	RETURN QUERY

		with strings_for_level as (
		select
			gd.l1_group_id group_id, 
			gd.l1_group_name group_name, 
			gd.l1_group_instance group_instance_label, 
			gd.leaf_group_id parent_id,
			st.string_id string_id,
			gd.system_id system_id
		from api.get_group_hierarchy(0, in_system_id) AS gd
		join meta.vw_string st on st.group_id = gd.leaf_group_id)
		--select * from strings
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_daily sp on s.string_id = sp.string_id
		where sp.bucket >= in_start_date AND sp.bucket < in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 day', sp.bucket), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
	
	
	END IF;
            
END;
$function$
;


grant all on function api.get_system_detailed_power_voltage_current_trend(int4, timestamp, timestamp, varchar) to customer_role;
-- >>> api_endpoints/system/api__get_system_power_voltage_current_trend.sql
drop function if exists api.get_system_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_system_power_voltage_current_trend(
	in_system_id integer, 
	in_start_date timestamp without time zone,
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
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
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 minute', sp.bucket) bucket,
			case 
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg), 2))
			end as calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 minute', sp.bucket);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket) bucket, 
			case 
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg), 2))
			end as calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 hour', sp.bucket);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket) bucket, 
			case 
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg), 2))
			end as calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_daily sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 day', sp.bucket);
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_power_voltage_current_trend(int4, timestamp, timestamp, varchar) TO customer_role;
