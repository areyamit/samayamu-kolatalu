-- GENERATED from release/V68.txt. Do not edit it manually.

-- >>> api_endpoints/overview/api__has_full_access.sql
-- DROP FUNCTION api.has_full_access();

CREATE OR REPLACE FUNCTION api.has_full_access()
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
DECLARE
    claims json;
    granularity text;
BEGIN
    BEGIN
        claims := current_setting('request.jwt.claims', true)::json;
        granularity := claims->>'custom:data_granularity';
        RETURN granularity = 'full';
    EXCEPTION WHEN OTHERS THEN
        RETURN false;
    END;
END;
$function$
;

GRANT EXECUTE ON FUNCTION api.has_full_access() TO authenticator;
GRANT EXECUTE ON FUNCTION api.has_full_access() TO customer_role;

-- >>> api_endpoints/group/api__get_string_list.sql
-- DROP FUNCTION api.get_string_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_string_list(in_group_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(string_name text, string_id integer, avg_soc numeric, sum_voltage numeric, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
   -- Base list of strings belonging to the specified group
	with string_list as(
	select vs.string_id,vs.string_num,gl.group_id,gl.system_id 
	from meta.vw_string vs 
	join meta.group_levels gl on vs.group_id=gl.group_id and gl.group_id=in_group_id
	where 
		gl.logical_delete_ind = FALSE
	),
-- Latest temperature readings (last 24h) for each string
temp_latest as(
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg	,	strlist.string_num	 
	from string_list strlist
	join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
	where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
	order by tdh.string_id, tdh.bucket desc  
),
-- Average temperatures per string
temp_data as(
	select Round(avg(tmp.temp_avg),2)  as avg_temp,tmp.string_id,tmp.string_num
	from temp_latest tmp
	group by tmp.string_id,tmp.string_num  -- Individual string aggregates
),
 -- Latest voltage readings (last 24h) for each string
 vol_latest AS (
        SELECT   distinct on (sp.string_id) sp.string_id, sp.bucket ,sp.string_voltage_sum
        FROM  string_list sl
        LEFT JOIN tsdata.string_power_minute  sp ON sl.string_id = sp.string_id
        where sp.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
		order by sp.string_id, sp.bucket desc 
    ),
  -- Latest state-of-charge readings (last 24h) 
   soc_latest as(
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max		 
	from  tsdata.soc_data_minute_avg tdh  
	JOIN string_list sl ON sl.string_id = tdh.string_id
	where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
	order by tdh.string_id, tdh.bucket desc 
),
-- Average SOC per string
soc_data as(
	select Round(avg(socl.soc_avg),2)  as average_soc,socl.string_id
	from soc_latest socl
	group by socl.string_id
)
-- Final formatted output
    SELECT
       ('String '|| LPAD(vs.string_num::TEXT, 2, '0')) as string_name,
		vs.string_id, 
        s.average_soc,
		Round(v.string_voltage_sum,2) as voltage_sum, 
        Round(t.avg_temp,1) as avg_temp
    from string_list vs
	left join temp_data t on t.string_id=vs.string_id
	left join vol_latest v on vs.string_id=v.string_id
	left join soc_data s on s.string_id=vs.string_id;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_list(int4, date, date) TO customer_role;
-- >>> api_endpoints/string/api__get_string_summary.sql
-- DROP FUNCTION api.get_string_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_string_summary(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_active_string bigint, count_inactive_string bigint, string_power numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_discharge_energy numeric, avg_charge_energy numeric, avg_run_time_hours bigint, avg_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_event bigint, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
 
BEGIN  
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;
 	
		RETURN QUERY 
			
			with string_list as (
			select * from meta.vw_string s where s.string_id = in_string_id
			),
			-- Get latest string measurements (last 24 hours before end_date)
			string_latest as (
				
				select  v.string_id,  v.string_current_avg,Round((v.string_power/1000),2) as string_power
				from tsdata.string_power_minute v
				join string_list s on s.string_id = v.string_id
				where v.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
				order by  v.bucket desc limit 1
			),
			-- Count active/inactive strings based on current readings
			final_string_active_count as (
				select count(string_current_avg) FILTER (WHERE string_current_avg != 0) as string_active_count,
				count(string_current_avg) FILTER (WHERE string_current_avg = 0) as string_inactive_count
				from string_latest
			),
			-- Count system events by severity (temporary implementation)
			event_count as (
				SELECT e.string_id, CASE WHEN et.severity = 1 THEN 1 ELSE 0 END AS faults,
					CASE WHEN et.severity = 2 THEN 1 ELSE 0 END AS warning
				from tsdata.event_data e
				join meta.event_types et on et.event_type_id = e.event_type_id
				join string_list s on s.string_id = e.string_id  
			),
			-- Count active/inactive strings based on current readings
			final_event_count as (
				select sum(faults) as fault_count,
					sum(warning) as warning_count
				from event_count
			),
			-- Get latest State of temperature data for each string
			temp_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max				 
				from string_list strlist
				join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
				order by tdh.string_id, tdh.bucket desc  
			),
			-- Aggregate SOC metrics 
			temp_data as(
				select Round(avg(temp_avg),2)  as temp_avg,Round(min(temp_min),2) as temp_min ,Round(max(temp_max),2) as temp_max
				from temp_latest
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max
						from string_list str
						join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
						where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
						order by tdh.string_id, tdh.bucket desc
			),
			-- Aggregate SOC metrics 
			soc_data as (
				select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as minimum_soc,Round(max(soc_max),2) as maximum_soc		   		
				from soc_latest
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
			step_data as (
			    select
			        COALESCE(sum(sc.energy_discharged),0)::numeric as dis_energy,
			        COALESCE(sum(sc.energy_charged),0)::numeric as chg_energy,
			        ROUND(avg(sc.total_discharge_duration),1)::numeric as avg_discharge_duration,
			        COALESCE(sum(sc.total_discharge_duration),0)::bigint as global_run_time
			    from tsdata.system_cycle sc
			    join string_list s
			        on s.system_id = sc.system_id
			    where sc.completed = TRUE
			      and sc.start_time between in_start_date and in_end_date
			)
			-- Final aggregated output combining all metrics
	        select 
					sac.string_active_count, sac.string_inactive_count,
					Round(vs.string_power,1) as block_power, e.average_soc, e.minimum_soc,  e.maximum_soc,
					round(cd.dis_energy,2), round(cd.chg_energy,2),
					cd.global_run_time as global_run_time_hours, cd.avg_discharge_duration as average_discharge_duration,
					COALESCE(ec.fault_count,0) as fault_event_count, COALESCE(ec.warning_count,0) as warning_event_count, COALESCE(ec.fault_count + ec.warning_count,0) as event_count,
					td.temp_avg, td.temp_min, td.temp_max
				from final_string_active_count sac, soc_data e,step_data cd,final_event_count ec, temp_data td,string_latest vs;

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_summary(int4, timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/string/api__get_string_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_string_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_soc_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz) AS bucket,
 			ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'minute' then
	RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated hourly soc data

	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz) AS bucket,
			ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_minute_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz) AS bucket,
		 	ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date 

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_string_temperature_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_temperature_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('5 minutes', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_minute bdd  -- Get minute temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket,tz);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket,tz);  -- Group results by time bucket


	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 day', bdd.bucket,tz), ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', bdd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_voltage_trend.sql
DROP FUNCTION IF EXISTS api.get_string_voltage_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_voltage_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('5 minutes', sph.bucket,tz),ROUND(AVG(sph.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes', sph.bucket,tz);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket,tz),ROUND(AVG(sph.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket,tz);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', spd.bucket,tz),ROUND(AVG(spd.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;



GRANT ALL ON FUNCTION api.get_string_voltage_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_power_trend.sql
DROP FUNCTION IF EXISTS api.get_string_power_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_power_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('5 minutes', sph.bucket,tz), ROUND((AVG(sph.string_power)/1000),2) AS string_power_sum
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes', sph.bucket,tz);  -- Group results by time bucket

	ELSIF  in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket,tz), ROUND((AVG(sph.string_power)/1000),2) AS string_power_sum
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket,tz);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', spd.bucket,tz), ROUND((AVG(spd.string_power)/1000),2) AS string_power_sum
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_power_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_power_voltage_current_trend.sql
drop function if exists api.get_string_power_voltage_current_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_string_power_voltage_current_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_power numeric, calc_voltage numeric, sum_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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

-- >>> api_endpoints/string/api__get_string_current_trend.sql
DROP FUNCTION IF EXISTS api.get_string_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_current_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('5 minutes', sph.bucket,tz),ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes', sph.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket,tz),ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket,tz);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT  time_bucket_gapfill('1 day', spd.bucket,tz),ROUND(AVG(spd.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date   --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_detailed_current_trend.sql
DROP FUNCTION IF EXISTS api.get_string_detailed_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_detailed_current_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    	time_bucket_gapfill('5 minutes', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname;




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
    	time_bucket_gapfill('1 hour', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname;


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
	    time_bucket_gapfill('1 day', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_detailed_power_trend.sql
DROP FUNCTION IF EXISTS api.get_string_detailed_power_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_detailed_power_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    	time_bucket_gapfill('5 minutes', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname;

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
    	time_bucket_gapfill('1 hour', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname;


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
	    time_bucket_gapfill('1 day', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_power_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_detailed_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_string_detailed_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_detailed_soc_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_soc numeric, max_soc numeric, min_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    time_bucket_gapfill('5 minutes', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname;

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
    time_bucket_gapfill('1 hour', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname;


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
	    time_bucket_gapfill('1 day', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname;
    	        
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_detailed_temperature_trend.sql
DROP FUNCTION IF EXISTS api.get_string_detailed_temperature_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_detailed_temperature_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_temp numeric, max_temp numeric, min_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
	    time_bucket_gapfill('5 minutes', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('5 minutes', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('5 minutes', dp.bucket,tz),sp.pbu_position,pbuname;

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
	    time_bucket_gapfill('1 hour', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('1 hour', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 hour', dp.bucket,tz),sp.pbu_position,pbuname;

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
	    time_bucket_gapfill('1 day', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname   -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname;
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_detailed_voltage_trend.sql
DROP FUNCTION IF EXISTS api.get_string_detailed_voltage_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_detailed_voltage_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, sum_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    	time_bucket_gapfill('5 minutes', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname;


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
    	time_bucket_gapfill('1 hour', dph.bucket,tz),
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
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname;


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
	    time_bucket_gapfill('1 day', dp.bucket,tz),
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
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_voltage_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_discharge_trend.sql
-- DROP FUNCTION api.get_string_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_string_discharge_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sum_discharge_energy numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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

-- >>> api_endpoints/string/api__get_string_duration_trend.sql
-- DROP FUNCTION api.get_string_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_string_duration_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

IF in_time_bucket = 'minute' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSIF in_time_bucket = 'hourly' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSE

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;

END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_cycle_string_list.sql
-- DROP FUNCTION api.get_cycle_string_list(int4);
CREATE OR REPLACE FUNCTION api.get_cycle_string_list(in_cycle_id integer)
 RETURNS TABLE(string_id int, charged_energy numeric, discharged_energy numeric,
        avg_charging_duration_hours numeric, avg_discharging_duration_hours numeric,
		 efficiency numeric,
		charged_plateau_energy numeric, discharged_plateau_energy numeric,plateau_energy_efficiency numeric,
		start_avg_soc numeric, end_avg_soc numeric
)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

RETURN QUERY
-- Get all strings cycle given cycle_id
	select s.string_id, s.energy_charged as charged_energy,s.energy_discharged as discharged_energy,
        s.avg_charging_duration_hours, s.avg_discharging_duration_hours,
		s.efficiency,
		s.plateau_energy_charged as charged_plateau_energy, s.plateau_energy_discharged as discharged_plateau_energy,s.plateau_energy_efficiency,
		s.start_avg_soc, s.end_avg_soc
	FROM tsdata.system_cycle c
    INNER JOIN tsdata.string_cycle s ON s.cycle_id = c.cycle_id
	JOIN meta.vw_system sy ON c.system_id =sy.system_id
	WHERE c.cycle_id = in_cycle_id -- Filter by input system ID
	order by s.string_id;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_cycle_string_list(int4) TO customer_role;

-- >>> api_endpoints/string/api__get_pbu_list.sql
-- DROP FUNCTION api.get_pbu_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_pbu_list(in_string_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(string_id integer, pbu_pos integer, pbu_name text, avg_soc numeric, sum_voltage numeric, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    RETURN QUERY
-- Define a Common Table Expression (CTE) to generate PBU names and positions for each string
with strings_with_pbu as (
    SELECT
        vs.string_id,
        gs.series AS soc_index,    -- Index to reference SOC/voltage/temperature array positions
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbu_name,   -- Generate PBU name (e.g., PBU01, PBU02)
		gs.series AS pbu_position  -- Numerical position of the PBU
    FROM
        meta.vw_string vs,
        generate_series(1, 28) AS gs(series)  -- Generate 28 PBUs per string
        WHERE vs.string_id=in_string_id    -- Input parameter: specific string ID
),
-- CTE to get latest State of Charge (SOC) values for each PBU in the last 24 hours
pbu_daily_soc as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.soc_avg[sp.soc_index] as soc_value,  -- Get SOC value using array index
    bucket
FROM
    strings_with_pbu sp
    left join tsdata.soc_data_minute_pbu dp
    ON sp.string_id = dp.string_id
    AND bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC  -- Get most recent record
),
-- CTE to get latest voltage values for each PBU in the last 24 hours
pbu_daily_vol as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.voltage_avg[sp.soc_index] as voltage_sum, -- Get voltage value using array index
    bucket
FROM
    strings_with_pbu sp
    left join tsdata.voltage_data_minute_pbu dp
    ON sp.string_id = dp.string_id
    AND bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC
),
-- CTE to get latest temperature values for each PBU in the last 24 hours
pbu_daily_tmp as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
     sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.temp_avg[sp.soc_index] as temp_avg_value,  -- Get temperature value using array index
    bucket
FROM strings_with_pbu sp
    left join
    tsdata.temperature_data_minute_pbu dp
   ON sp.string_id = dp.string_id
   AND bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC
),
-- Combine all metrics into a single dataset
pbu_list as(
SELECT

    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
   pd.soc_value as soc_avg_value,
    v.voltage_sum as voltage_sum_value,
    pt.temp_avg_value as temp_avg_value
FROM
    strings_with_pbu sp
    LEFT JOIN
    pbu_daily_soc pd
    ON sp.string_id = pd.string_id
    AND sp.pbu_name = pd.pbu_name
     LEFT join pbu_daily_vol v on sp.string_id = v.string_id 
     and  sp.pbu_name= v.pbu_name 
     --and pd.bucket=v.bucket
    LEFT join pbu_daily_tmp pt on sp.string_id = pt.string_id 
    and  sp.pbu_name= pt.pbu_name 
    --and pd.bucket=pt.bucket 
    )
-- Final aggregated output
SELECT pl.string_id,pl.pbu_position,pl.pbu_name,
 ROUND(avg(pl.soc_avg_value),1) as soc_avg,
    Round(avg(pl.voltage_sum_value),1) as sum_voltage,
    ROUND(avg(pl.temp_avg_value),1) as temp_avgerage
	from  pbu_list pl 
    
group by pl.string_id,pl.pbu_position,pl.pbu_name
order by pl.string_id,pl.pbu_position,pl.pbu_name;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_list(int4, date, date) TO customer_role;
-- >>> api_endpoints/pbu/api__get_pbu_summary.sql
-- DROP FUNCTION api.get_pbu_summary(int4, int4, date, date);

CREATE OR REPLACE FUNCTION api.get_pbu_summary(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date)
 RETURNS TABLE(pbu_power numeric, count_active_pbu bigint, count_offline_pbu bigint, avg_soc numeric, min_soc numeric, max_soc numeric, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN   
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;
 	
		RETURN QUERY 
			-- Get latest voltage and calculated power for a specific PBU position
			with pbu_latest as (
				select v.voltage_avg[in_pbu_position] as pbu_voltage,  (v.voltage_avg[in_pbu_position]*string_current_avg)/1000 as pbu_power   -- Access specific PBU position in voltage array
				from tsdata.voltage_data_minute_pbu v
				join meta.vw_string s on s.string_id = v.string_id and s.string_id = in_string_id   -- Filter by input string ID
				order by v.bucket desc limit 1 -- Get only the most recent record
			),
			-- Count active/inactive PBUs based on voltage readings
			final_pbu_active_count as (
				select count(pbu_voltage) FILTER (WHERE pbu_voltage != 0) as pbu_active_count,
					count(pbu_voltage) FILTER (WHERE pbu_voltage = 0) as pbu_inactive_count
				from pbu_latest
			),
			-- Get latest temperature readings for specific PBU position
			temp_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg[in_pbu_position] ,tdh.temp_min[in_pbu_position],tdh.temp_max[in_pbu_position]	-- Temperature array access			 
				from meta.vw_string s 
				join tsdata.temperature_data_minute_pbu tdh   on s.string_id=tdh.string_id and s.string_id = in_string_id  -- Filter by input string ID
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
				order by tdh.string_id, tdh.bucket desc  -- Get latest record per string
			),
			-- Aggregate temperature statistics
			temp_data as (
				select round(avg(td.temp_avg),1) as temp_avg, round(min(td.temp_min),1) as temp_min, round(max(td.temp_max),1) as temp_max
				from temp_latest td
			),
			-- Get latest State of Charge (SOC) readings for specific PBU position
			soc_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg[in_pbu_position],-- SOC array access
						tdh.soc_min[in_pbu_position],tdh.soc_max[in_pbu_position]
						from meta.vw_string  str
						join tsdata.soc_data_minute_pbu tdh   on str.string_id=tdh.string_id
						JOIN meta.vw_system s ON str.system_id =s.system_id and str.string_id = in_string_id  -- Filter by input string ID
						where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
						order by tdh.string_id, tdh.bucket desc -- Get latest record per string
			),
			-- Aggregate SOC statistics
			soc_data as (
				select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as minimum_soc,Round(max(soc_max),2) as maximum_soc 
		   		
				from soc_latest
			)
			-- Final combined output with cross-joined statistics
	        select 
					vl.pbu_power, sac.pbu_active_count, sac.pbu_inactive_count,
					e.average_soc, e.minimum_soc,  e.maximum_soc,
					td.temp_avg, td.temp_min, td.temp_max
				from final_pbu_active_count sac,soc_data e,pbu_latest vl
				CROSS JOIN temp_data td;

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_summary(int4,int4, date, date) TO customer_role;
-- >>> api_endpoints/pbu/api__get_pbu_soc_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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

-- >>> api_endpoints/pbu/api__get_pbu_current_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric, min_current numeric, max_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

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

-- >>> api_endpoints/pbu/api__get_pbu_detailed_power_voltage_current_trend.sql
-- DROP FUNCTION api.get_pbu_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_power_voltage_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, voltage numeric, power numeric, current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
			ROUND(AVG(v.voltage), 1) AS voltage,
		    ROUND(AVG(v.voltage * bdd.string_current), 1) AS power,
		    ROUND(AVG(bdd.string_current), 2) AS current
            
        FROM tsdata.voltage_current_data_minute_pbu_sensor bdd
		CROSS JOIN LATERAL (
		    SELECT CASE in_pbu_position
		        WHEN 1  THEN bdd.voltage01
		        WHEN 2  THEN bdd.voltage02
		        WHEN 3  THEN bdd.voltage03
		        WHEN 4  THEN bdd.voltage04
		        WHEN 5  THEN bdd.voltage05
		        WHEN 6  THEN bdd.voltage06
		        WHEN 7  THEN bdd.voltage07
		        WHEN 8  THEN bdd.voltage08
		        WHEN 9  THEN bdd.voltage09
		        WHEN 10 THEN bdd.voltage10
		        WHEN 11 THEN bdd.voltage11
		        WHEN 12 THEN bdd.voltage12
		        WHEN 13 THEN bdd.voltage13
		        WHEN 14 THEN bdd.voltage14
		        WHEN 15 THEN bdd.voltage15
		        WHEN 16 THEN bdd.voltage16
		        WHEN 17 THEN bdd.voltage17
		        WHEN 18 THEN bdd.voltage18
		        WHEN 19 THEN bdd.voltage19
		        WHEN 20 THEN bdd.voltage20
		        WHEN 21 THEN bdd.voltage21
		        WHEN 22 THEN bdd.voltage22
		        WHEN 23 THEN bdd.voltage23
		        WHEN 24 THEN bdd.voltage24
		        WHEN 25 THEN bdd.voltage25
		        WHEN 26 THEN bdd.voltage26
		        WHEN 27 THEN bdd.voltage27
		        WHEN 28 THEN bdd.voltage28
		    END AS voltage
		) v
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
			ROUND(AVG(v.voltage), 1) AS voltage,
		    ROUND(AVG(v.voltage * bdd.string_current), 1) AS power,
		    ROUND(AVG(bdd.string_current), 2) AS current
            
        FROM tsdata.voltage_current_data_hourly_pbu_sensor bdd
		CROSS JOIN LATERAL (
		    SELECT CASE in_pbu_position
		        WHEN 1  THEN bdd.voltage01
		        WHEN 2  THEN bdd.voltage02
		        WHEN 3  THEN bdd.voltage03
		        WHEN 4  THEN bdd.voltage04
		        WHEN 5  THEN bdd.voltage05
		        WHEN 6  THEN bdd.voltage06
		        WHEN 7  THEN bdd.voltage07
		        WHEN 8  THEN bdd.voltage08
		        WHEN 9  THEN bdd.voltage09
		        WHEN 10 THEN bdd.voltage10
		        WHEN 11 THEN bdd.voltage11
		        WHEN 12 THEN bdd.voltage12
		        WHEN 13 THEN bdd.voltage13
		        WHEN 14 THEN bdd.voltage14
		        WHEN 15 THEN bdd.voltage15
		        WHEN 16 THEN bdd.voltage16
		        WHEN 17 THEN bdd.voltage17
		        WHEN 18 THEN bdd.voltage18
		        WHEN 19 THEN bdd.voltage19
		        WHEN 20 THEN bdd.voltage20
		        WHEN 21 THEN bdd.voltage21
		        WHEN 22 THEN bdd.voltage22
		        WHEN 23 THEN bdd.voltage23
		        WHEN 24 THEN bdd.voltage24
		        WHEN 25 THEN bdd.voltage25
		        WHEN 26 THEN bdd.voltage26
		        WHEN 27 THEN bdd.voltage27
		        WHEN 28 THEN bdd.voltage28
		    END AS voltage
		) v
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
			ROUND(AVG(v.voltage), 1) AS voltage,
		    ROUND(AVG(v.voltage * bdd.string_current), 1) AS power,
		    ROUND(AVG(bdd.string_current), 2) AS current
            
        FROM tsdata.voltage_current_data_hourly_pbu_sensor bdd
		CROSS JOIN LATERAL (
		    SELECT CASE in_pbu_position
		        WHEN 1  THEN bdd.voltage01
		        WHEN 2  THEN bdd.voltage02
		        WHEN 3  THEN bdd.voltage03
		        WHEN 4  THEN bdd.voltage04
		        WHEN 5  THEN bdd.voltage05
		        WHEN 6  THEN bdd.voltage06
		        WHEN 7  THEN bdd.voltage07
		        WHEN 8  THEN bdd.voltage08
		        WHEN 9  THEN bdd.voltage09
		        WHEN 10 THEN bdd.voltage10
		        WHEN 11 THEN bdd.voltage11
		        WHEN 12 THEN bdd.voltage12
		        WHEN 13 THEN bdd.voltage13
		        WHEN 14 THEN bdd.voltage14
		        WHEN 15 THEN bdd.voltage15
		        WHEN 16 THEN bdd.voltage16
		        WHEN 17 THEN bdd.voltage17
		        WHEN 18 THEN bdd.voltage18
		        WHEN 19 THEN bdd.voltage19
		        WHEN 20 THEN bdd.voltage20
		        WHEN 21 THEN bdd.voltage21
		        WHEN 22 THEN bdd.voltage22
		        WHEN 23 THEN bdd.voltage23
		        WHEN 24 THEN bdd.voltage24
		        WHEN 25 THEN bdd.voltage25
		        WHEN 26 THEN bdd.voltage26
		        WHEN 27 THEN bdd.voltage27
		        WHEN 28 THEN bdd.voltage28
		    END AS voltage
		) v
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/pbu/api__get_pbu_detailed_soc_trend.sql
-- DROP FUNCTION api.get_pbu_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_minute_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/pbu/api__get_pbu_detailed_temperature_trend.sql
-- DROP FUNCTION api.get_pbu_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_temperature_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, temperature numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_minute_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
             Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
             Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/pbu/get_pbu_detailed_current_trend.sql
DROP FUNCTION IF EXISTS api.get_pbu_detailed_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.current01
                    WHEN 2  THEN bdd.current02
                    WHEN 3  THEN bdd.current03
                    WHEN 4  THEN bdd.current04
                    WHEN 5  THEN bdd.current05
                    WHEN 6  THEN bdd.current06
                    WHEN 7  THEN bdd.current07
                    WHEN 8  THEN bdd.current08
                    WHEN 9  THEN bdd.current09
                    WHEN 10 THEN bdd.current10
                    WHEN 11 THEN bdd.current11
                    WHEN 12 THEN bdd.current12
                    WHEN 13 THEN bdd.current13
                    WHEN 14 THEN bdd.current14
                    WHEN 15 THEN bdd.current15
                    WHEN 16 THEN bdd.current16
                    WHEN 17 THEN bdd.current17
                    WHEN 18 THEN bdd.current18
                    WHEN 19 THEN bdd.current19
                    WHEN 20 THEN bdd.current20
                    WHEN 21 THEN bdd.current21
                    WHEN 22 THEN bdd.current22
                    WHEN 23 THEN bdd.current23
                    WHEN 24 THEN bdd.current24
                    WHEN 25 THEN bdd.current25
                    WHEN 26 THEN bdd.current26
                    WHEN 27 THEN bdd.current27
                    WHEN 28 THEN bdd.current28
                END
            )::numeric AS current
        FROM tsdata.current_data_minute_pbu_sensor bdd
		INNER JOIN meta.vw_string s ON bdd.string_id = s.string_id
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;

    ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.current01
                    WHEN 2  THEN bdd.current02
                    WHEN 3  THEN bdd.current03
                    WHEN 4  THEN bdd.current04
                    WHEN 5  THEN bdd.current05
                    WHEN 6  THEN bdd.current06
                    WHEN 7  THEN bdd.current07
                    WHEN 8  THEN bdd.current08
                    WHEN 9  THEN bdd.current09
                    WHEN 10 THEN bdd.current10
                    WHEN 11 THEN bdd.current11
                    WHEN 12 THEN bdd.current12
                    WHEN 13 THEN bdd.current13
                    WHEN 14 THEN bdd.current14
                    WHEN 15 THEN bdd.current15
                    WHEN 16 THEN bdd.current16
                    WHEN 17 THEN bdd.current17
                    WHEN 18 THEN bdd.current18
                    WHEN 19 THEN bdd.current19
                    WHEN 20 THEN bdd.current20
                    WHEN 21 THEN bdd.current21
                    WHEN 22 THEN bdd.current22
                    WHEN 23 THEN bdd.current23
                    WHEN 24 THEN bdd.current24
                    WHEN 25 THEN bdd.current25
                    WHEN 26 THEN bdd.current26
                    WHEN 27 THEN bdd.current27
                    WHEN 28 THEN bdd.current28
                END
            )::numeric AS current
        FROM tsdata.current_data_hourly_pbu_sensor bdd
		INNER JOIN meta.vw_string s ON bdd.string_id = s.string_id
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;

    ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.current01
                    WHEN 2  THEN bdd.current02
                    WHEN 3  THEN bdd.current03
                    WHEN 4  THEN bdd.current04
                    WHEN 5  THEN bdd.current05
                    WHEN 6  THEN bdd.current06
                    WHEN 7  THEN bdd.current07
                    WHEN 8  THEN bdd.current08
                    WHEN 9  THEN bdd.current09
                    WHEN 10 THEN bdd.current10
                    WHEN 11 THEN bdd.current11
                    WHEN 12 THEN bdd.current12
                    WHEN 13 THEN bdd.current13
                    WHEN 14 THEN bdd.current14
                    WHEN 15 THEN bdd.current15
                    WHEN 16 THEN bdd.current16
                    WHEN 17 THEN bdd.current17
                    WHEN 18 THEN bdd.current18
                    WHEN 19 THEN bdd.current19
                    WHEN 20 THEN bdd.current20
                    WHEN 21 THEN bdd.current21
                    WHEN 22 THEN bdd.current22
                    WHEN 23 THEN bdd.current23
                    WHEN 24 THEN bdd.current24
                    WHEN 25 THEN bdd.current25
                    WHEN 26 THEN bdd.current26
                    WHEN 27 THEN bdd.current27
                    WHEN 28 THEN bdd.current28
                END
            )::numeric AS current
        FROM tsdata.current_data_hourly_pbu_sensor bdd
		INNER JOIN meta.vw_string s ON bdd.string_id = s.string_id
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

    END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_detailed_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
