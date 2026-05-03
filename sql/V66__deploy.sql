-- GENERATED from release/V66.txt. Do not edit it manually.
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
        SELECT time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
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
	SELECT time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s 
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step discharge data aggregated to daily from Materialized view (UPDATED: TZ compatible)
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
drop function if exists api.get_customer_detailed_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_power_voltage_current_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, calc_voltage numeric, sum_power numeric, sum_current numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return 5-minute aggregated power data for the all systems of a customer
		RETURN QUERY 
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- ≡ƒº⌐ system ID
				in_start_date::timestamptz AS start_date,  -- ≡ƒº⌐ start date
				in_end_date::timestamptz AS end_date     -- ≡ƒº⌐ end date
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
		join tsdata.string_power_5minute sp on sp.string_id = st.string_id  -- Get 5-minute averaged power data from Materialized view (UPDATED: proper power averaging)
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
				in_customer_id::INT AS customer_id,             -- ≡ƒº⌐ system ID
				in_start_date::timestamptz AS start_date,  -- ≡ƒº⌐ start date
				in_end_date::timestamptz AS end_date     -- ≡ƒº⌐ end date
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
				in_customer_id::INT AS customer_id,             -- ≡ƒº⌐ system ID
				in_start_date::timestamptz AS start_date,  -- ≡ƒº⌐ start date
				in_end_date::timestamptz AS end_date     -- ≡ƒº⌐ end date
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
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id  -- Get hourly soc data from Materialized view (updated for TZ compatibility)
		WHERE
			sp.bucket BETWEEN  p.start_date AND p.end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', sp.bucket,tz),sys.system_id,sys.system_name;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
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
				in_customer_id::INT AS customer_id,             -- ðŸ§© system ID
				in_start_date::timestamptz AS start_date,  -- ðŸ§© start date
				in_end_date::timestamptz AS end_date     -- ðŸ§© end date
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
		join tsdata.string_power_5minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('5 minutes', sp.bucket,tz);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- ðŸ§© system ID
				in_start_date::timestamptz AS start_date,  -- ðŸ§© start date
				in_end_date::timestamptz AS end_date     -- ðŸ§© end date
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
				in_customer_id::INT AS customer_id,             -- ðŸ§© system ID
				in_start_date::timestamptz AS start_date,  -- ðŸ§© start date
				in_end_date::timestamptz AS end_date     -- ðŸ§© end date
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
    JOIN tsdata.string_power_5minute sp ON sp.string_id = st.string_id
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
		WITH valid_strings AS (
	    SELECT DISTINCT v.string_id
	    FROM meta.vw_string v
	    WHERE v.system_id = in_system_id
	      AND v.group_id IN (
	          SELECT leaf_group_id
	          FROM api.get_group_details(in_group_id, in_system_id)
	      )
		),
		per_string AS (
		    SELECT
		        time_bucket_gapfill('5 minutes', sp.bucket, tz) AS bucket,
		        sp.string_id,
		        AVG(sp.string_current_avg) AS avg_current,
		        SUM(sp.string_power) AS sum_power
	    FROM tsdata.string_power_5minute sp
		    JOIN valid_strings vs ON vs.string_id = sp.string_id
		    WHERE sp.bucket >= in_start_date
		      AND sp.bucket < in_end_date
		    GROUP BY time_bucket_gapfill('5 minutes', sp.bucket, tz), sp.string_id
		)
		SELECT
		    per_string.bucket,
		    CASE
		        WHEN SUM(per_string.avg_current) = 0 THEN 0
		        ELSE ABS(ROUND(SUM(per_string.sum_power) / SUM(per_string.avg_current), 2))
		    END AS calc_voltage,
		    ROUND(SUM(per_string.avg_current), 2) AS sum_current,
		    ROUND(SUM(per_string.sum_power)/1000, 2) AS sum_power
		FROM per_string
		GROUP BY per_string.bucket
		ORDER BY per_string.bucket;

	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
		WITH valid_strings AS (
        SELECT DISTINCT v.string_id
        FROM meta.vw_string v
        WHERE v.system_id = in_system_id
          AND v.group_id IN (
              SELECT leaf_group_id
              FROM api.get_group_details(in_group_id, in_system_id)
          )
	    ),
	    per_string AS (
	        SELECT
	            time_bucket_gapfill('1 hour', sp.bucket, tz) AS bucket,
	            sp.string_id,
	            AVG(sp.string_current_avg) AS avg_current,
	            SUM(sp.string_power) AS sum_power
	        FROM tsdata.string_power_hourly sp
	        JOIN valid_strings vs ON vs.string_id = sp.string_id
	        WHERE sp.bucket >= in_start_date
	          AND sp.bucket < in_end_date
	        GROUP BY time_bucket_gapfill('1 hour', sp.bucket, tz), sp.string_id
	    )
	    SELECT
	        per_string.bucket,
	        CASE
	            WHEN SUM(per_string.avg_current) = 0 THEN 0
	            ELSE ABS(ROUND(SUM(per_string.sum_power) / SUM(per_string.avg_current), 2))
	        END AS calc_voltage,
	        ROUND(SUM(per_string.avg_current), 2) AS sum_current,
	        ROUND(SUM(per_string.sum_power)/1000, 2) AS sum_power
	    FROM per_string
	    GROUP BY per_string.bucket
	    ORDER BY per_string.bucket;
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		WITH valid_strings AS (
        SELECT DISTINCT v.string_id
        FROM meta.vw_string v
        WHERE v.system_id = in_system_id
          AND v.group_id IN (
              SELECT leaf_group_id
              FROM api.get_group_details(in_group_id, in_system_id)
          )
	    ),
	    per_string AS (
	        SELECT
	            time_bucket_gapfill('1 day', sp.bucket, tz) AS bucket,
	            sp.string_id,
	            AVG(sp.string_current_avg) AS avg_current,
	            SUM(sp.string_power) AS sum_power
	        FROM tsdata.string_power_hourly sp
	        JOIN valid_strings vs ON vs.string_id = sp.string_id
	        WHERE sp.bucket >= in_start_date
	          AND sp.bucket < in_end_date
	        GROUP BY time_bucket_gapfill('1 day', sp.bucket, tz), sp.string_id
	    )
	    SELECT
	        per_string.bucket,
	        CASE
	            WHEN SUM(per_string.avg_current) = 0 THEN 0
	            ELSE ABS(ROUND(SUM(per_string.sum_power) / SUM(per_string.avg_current), 2))
	        END AS calc_voltage,
	        ROUND(SUM(per_string.avg_current), 2) AS sum_current,
	        ROUND(SUM(per_string.sum_power)/1000, 2) AS sum_power
	    FROM per_string
	    GROUP BY per_string.bucket
	    ORDER BY per_string.bucket;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- DROP FUNCTION api.get_leaf_group_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_leaf_group_detailed_power_voltage_current_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, sum_power numeric, sum_current numeric, calc_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    ----------------------------------------------------------------------
    -- MINUTE
    ----------------------------------------------------------------------
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', sp.bucket, tz) AS bucket,
            'String ' || LPAD(v.string_num::text, 2, '0')   AS group_name,
            'String'                                        AS group_type,
            ROUND(SUM(sp.string_power) / 1000.0, 2)         AS sum_power,
            ROUND(SUM(sp.string_current_avg), 2)            AS sum_current,
            CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
                 ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
            END                                             AS calc_voltage
        FROM meta.vw_string v
        JOIN tsdata.string_power_5minute sp 
            ON sp.string_id = v.string_id
        WHERE 
            v.system_id = in_system_id AND
            v.group_id  = in_group_id AND
            sp.bucket >= in_start_date AND
            sp.bucket <  in_end_date
        GROUP BY 1, v.string_num
        ORDER BY 1, v.string_num;

    ----------------------------------------------------------------------
    -- HOURLY
    ----------------------------------------------------------------------
    ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', sp.bucket, tz) AS bucket,
            'String ' || LPAD(v.string_num::text, 2, '0')   AS group_name,
            'String'                                        AS group_type,
            ROUND(SUM(sp.string_power) / 1000.0, 2)         AS sum_power,
            ROUND(SUM(sp.string_current_avg), 2)            AS sum_current,
            CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
                 ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
            END                                             AS calc_voltage
        FROM meta.vw_string v
        JOIN tsdata.string_power_hourly sp 
            ON sp.string_id = v.string_id
        WHERE 
            v.system_id = in_system_id AND
            v.group_id  = in_group_id AND
            sp.bucket >= in_start_date AND
            sp.bucket <  in_end_date
        GROUP BY 1, v.string_num
        ORDER BY 1, v.string_num;

    ----------------------------------------------------------------------
    -- DAILY
    ----------------------------------------------------------------------
    ELSE
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', sp.bucket, tz) AS bucket,
            'String ' || LPAD(v.string_num::text, 2, '0')   AS group_name,
            'String'                                        AS group_type,
            ROUND(SUM(sp.string_power) / 1000.0, 2)         AS sum_power,
            ROUND(SUM(sp.string_current_avg), 2)            AS sum_current,
            CASE WHEN SUM(sp.string_current_avg) = 0 THEN 0.0
                 ELSE ABS(ROUND(SUM(sp.string_power) / SUM(sp.string_current_avg), 2))
            END                                             AS calc_voltage
        FROM meta.vw_string v
        JOIN tsdata.string_power_hourly sp 
            ON sp.string_id = v.string_id
        WHERE 
            v.system_id = in_system_id AND
            v.group_id  = in_group_id AND
            sp.bucket >= in_start_date AND
            sp.bucket <  in_end_date
        GROUP BY 1, v.string_num
        ORDER BY 1, v.string_num;

    END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_leaf_group_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
DROP FUNCTION IF EXISTS api.get_system_detailed_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_power_voltage_current_trend(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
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
			time_bucket_gapfill('5 minutes', sp.bucket,tz) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_5minute sp on s.string_id = sp.string_id
		where 
			sp.bucket BETWEEN in_start_date AND in_end_date  -- Filter by date range
		GROUP BY time_bucket_gapfill('5 minutes', sp.bucket,tz), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
		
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
			time_bucket_gapfill('1 hour', sp.bucket,tz) bucket,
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
		where sp.bucket BETWEEN in_start_date AND in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket,tz), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
	
	
 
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
			time_bucket_gapfill('1 day', sp.bucket,tz) bucket,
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
		where sp.bucket BETWEEN in_start_date AND in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
	
	
	END IF;
            
END;
$function$
;



grant all on function api.get_system_detailed_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) to customer_role;
-- DROP FUNCTION api.get_system_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_system_power_voltage_current_trend(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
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
				in_system_id::INT AS system_id,             -- ðŸ§© system ID
				in_start_date::timestamptz AS start_date,  -- ðŸ§© start date
				in_end_date::timestamptz AS end_date     -- ðŸ§© end date
		)
		SELECT
			time_bucket_gapfill('5 minutes', sp.bucket,tz) bucket,
			case 
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg), 2))
			end as calc_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power))/1000,2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_5minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket BETWEEN  p.start_date AND p.end_date
		group by time_bucket_gapfill('5 minutes', sp.bucket,tz);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- ðŸ§© system ID
				in_start_date::timestamptz AS start_date,  -- ðŸ§© start date
				in_end_date::timestamptz AS end_date     -- ðŸ§© end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket,tz) bucket, 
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
			sp.bucket BETWEEN  p.start_date AND p.end_date 
		group by time_bucket_gapfill('1 hour', sp.bucket,tz);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- ðŸ§© system ID
				in_start_date::timestamptz AS start_date,  -- ðŸ§© start date
				in_end_date::timestamptz AS end_date     -- ðŸ§© end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket,tz) bucket, 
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
			sp.bucket BETWEEN  p.start_date AND p.end_date 
		group by time_bucket_gapfill('1 day', sp.bucket,tz);
	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
