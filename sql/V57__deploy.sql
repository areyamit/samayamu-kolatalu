-- GENERATED from release/V57.txt. Do not edit it manually.

-- >>> api_endpoints/customer/api__get_system_list.sql
CREATE OR REPLACE FUNCTION api.get_system_list(in_customer_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(customer_name text, system_id integer, system_name text, count_string bigint, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all strings belonging to the specified customer
with string_list as(
		select str.string_id,s.system_id,s.customer_id,s.system_name from meta.strings str
 		JOIN meta.vw_system s ON str.system_id =s.system_id
		WHERE s.customer_id = in_customer_id -- Filter by input customer ID
),
-- Get latest State of Charge (SOC) readings for each string
soc_data as (
		select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg, -- Get most recent record per string
					tdh.soc_min,tdh.soc_max ,sl.system_id
		from string_list sl
		join tsdata.soc_data_minute_avg tdh   on sl.string_id=tdh.string_id
		where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by tdh.string_id, tdh.bucket desc -- Latest record first
),
-- Count total strings per system
str_count as (
	select count(s.*)::bigint as string_count  , s.system_id
	from string_list s
	group by s.system_id -- Aggregate per system
),
-- Calculate average SOC per system
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data	socd
		group by socd.system_id -- Average across all strings in system
),
-- Aggregate energy metrics from daily step data
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			(sum(CASE WHEN sd.step_type_id=3 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_discharge_energy, -- Sum discharge energy
			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy, -- Sum charge energy
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration		-- Total duration across all steps
		from  string_list stl
		join tsdata.step_daily sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Get latest power readings for each string (data in last 15 minutes)
string_latest as (
		SELECT distinct on (spm.string_id) spm.string_id, spm.string_current_avg, spm.bucket, sls.system_id   -- Most recent reading per string
		FROM tsdata.string_power_minute spm
		JOIN string_list sls ON sls.string_id = spm.string_id
		where spm.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by spm.string_id, spm.bucket desc
),
-- Determine system status based on data freshness (15-minute window)
-- All timestamps in database are UTC (timestampz type)
-- Status determined by checking if most recent data is within 15 minutes
system_status AS (
    	SELECT  stl.system_id,
        CASE
            WHEN MAX(stl.bucket) >= NOW() - INTERVAL '15 minutes' THEN 'online'              -- Data received in last 15 minutes (UTC)
            ELSE 'Offline'                                                                    -- No data in last 15 minutes (UTC)
        END AS status
    	FROM string_latest stl
    	GROUP BY stl.system_id
)
-- Final output combining all metrics
-- NOTE: Join to meta.vw_system directly to ensure system_name is never NULL when step_data is empty
select vc.customer_name,strc.system_id,vs.system_name,strc.string_count ,Round(sd.global_charge_energy,2),Round(sd.global_discharge_energy,2),
		sd.avg_duration ,soc.avg_soc, ss.status
from meta.vw_customer vc
left join meta.vw_system vs on vc.customer_id=vs.customer_id
left join step_data sd on sd.customer_id=vc.customer_id
left join system_status ss on vs.system_id=ss.system_id
left join agg_soc_data soc on vs.system_id=soc.system_id
left join str_count strc on vs.system_id=strc.system_id
where vc.customer_id= in_customer_id
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_list(int4, date, date) TO customer_role;
-- >>> api_endpoints/group/api__get_group_list.sql
-- DROP FUNCTION api.get_group_list(int4, int4, date, date);

CREATE OR REPLACE FUNCTION api.get_group_list(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(group_id integer, count_string bigint, parent_name text, parent_type text, sum_discharge_energy numeric, sum_charge_energy numeric, sum_power numeric, avg_temp numeric, avg_soc numeric, avg_soh numeric, status text, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY

with grp_hierarchy as(
	-- Get group hierarchy structure and associated string IDs
	select 	ggh.leaf_group_id, ggh.system_id, ggh.group_id , ggh.l1_group_name ,ggh.l1_group_instance,ggh.l2_group_instance, 
			ggh.l1_group_id ,ggh.l2_group_name , ggh.l2_group_id ,str.string_id ,ggh.is_leaf
	from api.get_group_hierarchy(in_group_id ,in_system_id) ggh 
	join meta.vw_string str on str.group_id=leaf_group_id
),

str_count as(
	-- Count number of strings per parent group
	select count(*) as string_count,l1_group_id from grp_hierarchy
	group by l1_group_id
),

grp_count as(
	-- Create formatted parent group names and types
	SELECT  --l2_group_name as child_group_name ,count(distinct(l2_group_id)) as child_count ,
			(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as parent_name, gh.l1_group_name as parent_type,gh.l1_group_id,gh.is_leaf
	from grp_hierarchy  gh
	group by gh.l2_group_name,gh.l1_group_name,gh.l1_group_instance,gh.l1_group_id,gh.is_leaf
),

tot_energy as( 
	-- Calculate total charge/discharge energy in kWh
	select (sum(CASE WHEN sd.step_type_id = 3 THEN sd.energy_sum ELSE 0 END)/1000)::numeric AS global_discharge_energy,
		   (sum(CASE WHEN sd.step_type_id = 2 THEN sd.energy_sum ELSE 0 END)/1000)::numeric AS global_charge_energy,l1_group_id
	from grp_hierarchy gh 
	join tsdata.step_daily sd on gh.string_id=sd.string_id
	where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
	group by l1_group_id
),

step_latest as(
	-- Get latest power measurements for each string
	SELECT  distinct on (sh.string_id) sh.string_id, sh.bucket,sh.string_power,sh.string_current_avg,gh.l1_group_id
    FROM tsdata.string_power_minute sh
    JOIN grp_hierarchy gh ON gh.string_id = sh.string_id
    where sh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by sh.string_id, sh.bucket desc		-- Ensures latest reading per string			
),

grp_pwr as (
	-- Aggregate power metrics per group
	select 
 		--sum(CASE WHEN string_power > 0 THEN (string_power/1000) ELSE 0 END)::numeric AS sum_power,
		--sum(CASE WHEN string_power < 0 THEN (string_power/1000) ELSE 0 END)::bigint AS charge_power,
		--sum(CASE WHEN string_power = 0 THEN (string_power/1000) ELSE 0 END)::bigint AS rest_power,
		l1_group_id,Round(sum(ABS(string_power/1000)),2) ::numeric as sum_power
	from step_latest 
	group by l1_group_id
),

temp_latest as(
	-- Get latest temperature readings
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max,ghh.l1_group_id				 
	from grp_hierarchy ghh
	join tsdata.temperature_data_minute tdh   on ghh.string_id=tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc  
),

temp_data as(
	-- Calculate temperature statistics
	select Round(avg(temp_avg),2)  as avg_temp,Round(min(temp_min),2) as min_temp ,Round(max(temp_max),2) as max_temp,l1_group_id
	from temp_latest
	group by l1_group_id
),

soc_latest as(
	 -- Get latest state-of-charge readings
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max,ghh.l1_group_id		 
	from  tsdata.soc_data_minute_avg tdh  
	JOIN grp_hierarchy ghh ON ghh.string_id = tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc 
),

soc_data as(
	-- Calculate SOC statistics
	select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as mini_soc ,Round(max(soc_max),2) as maxum_soc,l1_group_id
	from soc_latest
	group by l1_group_id
),

soh_latest as(
	-- Get latest state-of-health measurements
	select  distinct on (soh.string_id) soh.string_id, soh.clock_time , soh.string_soh as soh_avg ,
			soh.string_soh as soh_max, soh.string_soh as soh_min, sl.l1_group_id	 
	from  tsdata.step_soh_data soh  	
	JOIN grp_hierarchy sl ON sl.string_id = soh.string_id
	where 
		soh.clock_time between (in_end_date - INTERVAL '1 days' ) and (in_end_date + INTERVAL '1 days' )
	order by soh.string_id, soh.clock_time desc 
),

soh_data as(
	-- Calculate SOH statistics
	select Round(avg(soh_avg),2)  as avg_soh,Round(min(soh_min),2) as min_soh ,Round(max(soh_max),2) as max_soh,l1_group_id
	from soh_latest
	group by l1_group_id
),

group_status AS (
		-- Determine group status based on data freshness (15-minute window)
		-- All timestamps in database are UTC (timestampz type)
		-- Status determined by checking if most recent data is within 15 minutes
    	SELECT l1_group_id, 
			CASE 
            WHEN MAX(bucket) >= NOW() - INTERVAL '15 minutes' THEN 'online'              -- Data received in last 15 minutes (UTC)
            ELSE 'Offline'                                                               -- No data in last 15 minutes (UTC)
        END AS status
    	FROM step_latest
    	GROUP BY l1_group_id
)
-- Final aggregated dataset
select 	sc.l1_group_id,sc.string_count,gc.parent_name,gc.parent_type,Round(te.global_discharge_energy,2),Round(te.global_charge_energy,2),
		Round(grpp.sum_power,2),tmpd.avg_temp,socd.average_soc,sohd.avg_soh,gs.status,gc.is_leaf
from 	str_count sc 
left join 	grp_count gc on sc.l1_group_id=gc.l1_group_id
left join 	tot_energy te on sc.l1_group_id=te.l1_group_id
left join 	grp_pwr grpp on sc.l1_group_id=grpp.l1_group_id
left join 	temp_data tmpd on sc.l1_group_id=tmpd.l1_group_id
left join	soc_data socd on sc.l1_group_id=socd.l1_group_id
left join	soh_data sohd on sc.l1_group_id=sohd.l1_group_id
left join 	group_status gs on sc.l1_group_id=gs.l1_group_id;
 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_list(int4, int4, date, date) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_list.sql
CREATE OR REPLACE FUNCTION api.get_fleet_list(in_start_date date, in_end_date date)
 RETURNS TABLE(customer_id integer, customer_name text, system_id integer, system_name text, sys_latitude double precision, sys_longitude double precision, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Base list of strings with their parent system and customer
with string_list as(
		select str.string_id,s.system_id,s.customer_id,s.system_name
		from meta.vw_string str
 		JOIN meta.vw_system s ON str.system_id =s.system_id
),
 -- Latest SOC (State of Charge) readings from previous 24 hours
soc_data as (
		select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,sl.system_id
		from string_list sl
		join tsdata.soc_data_minute_avg tdh   on sl.string_id=tdh.string_id
		where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND in_end_date
		order by tdh.string_id, tdh.bucket desc
),
-- System-level SOC averages
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data	socd
		group by socd.system_id
),
-- Energy step data aggregated to kWh
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			(sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_discharge_energy,
			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration
		from  string_list stl
		join tsdata.step_daily sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND in_end_date
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Latest data readings for status determination (data in last 15 minutes)
string_latest as (
		select distinct on (spmm.string_id) spmm.string_id, spmm.bucket,spmm.string_current_avg,strl.system_id
		from string_list strl
		join tsdata.string_power_minute spmm   on strl.string_id=spmm.string_id
		where spmm.bucket between (in_end_date - INTERVAL '1 days' ) AND in_end_date
		order by spmm.string_id, spmm.bucket desc
),
-- System status based on data freshness (15-minute window)
-- All timestamps in database are UTC (timestampz type)
-- Status determined by checking if most recent data is within 15 minutes
system_status AS (
    	SELECT strl.system_id,
				CASE
            WHEN MAX(strl.bucket) >= NOW() - INTERVAL '15 minutes' THEN 'online'              -- Data received in last 15 minutes (UTC)
            ELSE 'Offline'                                                                    -- No data in last 15 minutes (UTC)
        END AS status
    	FROM string_latest strl
    	GROUP BY strl.system_id
)
-- Final aggregation with customer context
select vc.customer_id,vc.customer_name,vs.system_id,vs.system_name,vs.location_lat,vs.location_long,round(std.global_charge_energy,2),round(std.global_discharge_energy,2),std.avg_duration ,soc.avg_soc, ss.status
from meta.vw_customer vc
join meta.vw_system vs on vs.customer_id=vc.customer_id
left join step_data std on std.system_id=vs.system_id
left join system_status ss on vs.system_id=ss.system_id
left join agg_soc_data soc on vs.system_id=soc.system_id;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_list( date,  date)TO customer_role;
-- >>> api_endpoints/realtime/api__get_realtime_customer_list.sql
-- DROP FUNCTION api.get_realtime_customer_list(int4, int4);
-- Note: DROP commented out - first deployment of new function

CREATE OR REPLACE FUNCTION api.get_realtime_customer_list(in_limit integer, in_offset integer)
 RETURNS TABLE(system_id integer, system_name text, status text, current_power_kw numeric, energy_today_kwh numeric, alerts_count bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    -- Step 1: Identify "Active" strings that sent data in the last 15 minutes
    WITH active_strings AS (
        SELECT DISTINCT ON (spm.string_id) 
               spm.string_id, 
               spm.string_power,
               s.system_id
        FROM tsdata.string_power_minute spm -- Real-time power table
        JOIN meta.vw_string s ON spm.string_id = s.string_id -- Link strings to systems
        WHERE spm.bucket >= (NOW() - INTERVAL '15 minutes') -- "Active" definition
        ORDER BY spm.string_id, spm.bucket DESC -- Get the latest reading for each string
    ),
    
    -- Step 2: Aggregate string data to System Level
    system_metrics AS (
        SELECT 
            ast.system_id,
            ROUND(SUM(ast.string_power) / 1000.0, 2) AS total_power_kw, -- Convert W to kW
            CASE 
                WHEN SUM(ast.string_power) > 0 THEN 'Discharging'
                WHEN SUM(ast.string_power) < 0 THEN 'Charging'
                ELSE 'Resting'
            END AS system_status
        FROM active_strings ast
        GROUP BY ast.system_id
    ),
    
    -- Step 3: Get Energy Discharged Today (step_type_id = 3)
    energy_today AS (
        SELECT 
            vs.system_id,
            ROUND(SUM(sd.energy_sum), 2) AS total_energy_today
        FROM meta.vw_string vs
        JOIN tsdata.step_daily sd ON vs.string_id = sd.string_id -- Daily summary
        WHERE sd.bucket = CURRENT_DATE -- Filter for today's date
          AND sd.step_type_id = 3 -- 3 is for Discharge energy
        GROUP BY vs.system_id
    )

    -- Final Step: Combine everything with System Metadata
    SELECT 
        vs.system_id,
        vs.system_name,
        COALESCE(sm.system_status, 'Resting') AS status,
        COALESCE(sm.total_power_kw, 0) AS current_power_kw,
        COALESCE(et.total_energy_today, 0) AS energy_today_kwh,
        0::bigint AS alerts_count -- Hardcoded as 0 as per requirement
    FROM meta.vw_system vs -- System metadata view
    JOIN system_metrics sm ON vs.system_id = sm.system_id -- Only show systems that are active
    LEFT JOIN energy_today et ON vs.system_id = et.system_id
    ORDER BY vs.system_name
    LIMIT in_limit OFFSET in_offset; -- Pagination logic
END;
$function$
;


GRANT ALL ON FUNCTION api.get_realtime_customer_list(int4, int4) TO customer_role;

-- >>> api_endpoints/realtime/api__get_realtime_fleet_discharge_power.sql
-- DROP FUNCTION api.get_realtime_fleet_discharge_power(timestamptz, bpchar);
-- Note: DROP commented out - first deployment of new function

CREATE OR REPLACE FUNCTION api.get_realtime_fleet_discharge_power(in_start_date timestamp with time zone, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, discharge_power numeric)
 LANGUAGE plpgsql
AS $function$
DECLARE
    -- End timestamp is always the current system time
    in_end_date timestamp with time zone := now();
BEGIN
    
    -- Real-Time Global Discharge Power Trend
    RETURN QUERY
    SELECT 
        -- 1. Using time_bucket_gapfill to ensure continuous 1-minute data points for UI
        -- sp.bucket refers to the table column specifically to avoid ambiguity
        time_bucket_gapfill('1 minute', sp.bucket, tz, in_start_date, in_end_date) AS bucket,
        
        -- 2. Logic: Sum only positive power values (Discharging strings)
        -- COALESCE handles missing data by returning 0 instead of NULL
        COALESCE(SUM(sp.string_power), 0)::numeric AS discharge_power
        
    FROM 
        tsdata.string_power_minute sp -- Minute-level pre-aggregated power data
    -- 3. Security Layer: Join with vw_string which filters data by CURRENT_USER
    -- This ensures a user only sees data they are authorized to access (RBAC)
    INNER JOIN meta.vw_string s ON sp.string_id = s.string_id 
    WHERE 
        -- 4. Filters: Date range and Discharge logic (>0)
        sp.bucket BETWEEN in_start_date AND in_end_date
        AND sp.string_power > 0
        
    GROUP BY 
        1 -- Uses positional reference for the first column (bucket) to avoid ambiguity
    ORDER BY 
        1 DESC; -- Ordered by the latest minute first
        
END;
$function$
;


GRANT ALL ON FUNCTION api.get_realtime_fleet_discharge_power(timestamptz, bpchar) TO customer_role;

-- >>> api_endpoints/realtime/api__get_realtime_summary.sql
-- DROP FUNCTION api.get_realtime_summary();
-- Note: DROP commented out - first deployment of new function

CREATE OR REPLACE FUNCTION api.get_realtime_summary()
 RETURNS TABLE(total_systems bigint, total_strings bigint, active_systems bigint, active_strings bigint, discharged_energy_today numeric, discharged_energy_yesterday numeric, discharged_energy_7day_avg numeric, total_stored_energy numeric, fleet_avg_soc numeric, cycles_today bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    WITH 
    -- ------------------------------------------------------------------
    -- 1. INVENTORY
    -- We use 'meta.vw_system' and 'meta.vw_string' to apply RLS.
    -- ------------------------------------------------------------------
    inventory_counts AS (
        SELECT 
            (SELECT count(*) FROM meta.vw_system)::BIGINT as sys_count,
            (SELECT count(*) FROM meta.vw_string)::BIGINT as str_count
    ),

    -- ------------------------------------------------------------------
    -- 2. ACTIVE STATUS (Source: Materialized View 'soc_data_minute_avg')
    -- Logic: Heartbeat check (Data received in last 15 mins).
    -- ------------------------------------------------------------------
    active_data AS (
        SELECT DISTINCT s.string_id, s.system_id 
        FROM tsdata.soc_data_minute_avg d
        JOIN meta.vw_string s ON d.string_id = s.string_id
        WHERE d.bucket >= NOW() - INTERVAL '15 minutes'
    ),
    active_aggregates AS (
        SELECT 
            count(DISTINCT system_id)::BIGINT as active_sys_count,
            count(DISTINCT string_id)::BIGINT as active_str_count
        FROM active_data
    ),

    -- ------------------------------------------------------------------
    -- 3. ENERGY STATS (Source: tsdata.system_cycle)
    -- Logic: Aggregating energy_discharged based on start_time.
    -- ------------------------------------------------------------------
    energy_calc AS (
        SELECT
            COALESCE(SUM(CASE WHEN c.start_time >= CURRENT_DATE THEN c.energy_discharged ELSE 0 END), 0)::NUMERIC as energy_today,
            COALESCE(SUM(CASE WHEN c.start_time >= CURRENT_DATE - 1 AND c.start_time < CURRENT_DATE THEN c.energy_discharged ELSE 0 END), 0)::NUMERIC as energy_yesterday,
            COALESCE(SUM(CASE WHEN c.start_time >= CURRENT_DATE - 8 AND c.start_time < CURRENT_DATE - 1 THEN c.energy_discharged END) / 7.0, 0)::NUMERIC as energy_7day_avg
        FROM tsdata.system_cycle c
        JOIN meta.vw_system s ON c.system_id = s.system_id
        WHERE c.start_time >= CURRENT_DATE - 8
    ),

    -- ------------------------------------------------------------------
    -- 4. FLEET SOC (Source: Weighted Avg using MV)
    -- Logic: (Sum of (SoC * Capacity)) / Total Capacity.
    -- ------------------------------------------------------------------
    latest_string_soc AS (
        SELECT DISTINCT ON (d.string_id)
            d.string_id,
            s.system_id,
            d.soc_avg as avg_soc
        FROM tsdata.soc_data_minute_avg d
        JOIN meta.vw_string s ON d.string_id = s.string_id
        WHERE d.bucket >= NOW() - INTERVAL '24 hours' -- Lookback window to catch latest
        ORDER BY d.string_id, d.bucket DESC
    ),
    system_level_storage AS (
        SELECT 
            lss.system_id,
            AVG(lss.avg_soc) as sys_avg_soc,
            sys.nameplate_energy
        FROM latest_string_soc lss
        JOIN meta.vw_system sys ON lss.system_id = sys.system_id
        GROUP BY lss.system_id, sys.nameplate_energy
    ),
    fleet_stats AS (
        SELECT
            SUM((sys_avg_soc / 100.0) * nameplate_energy)::NUMERIC as total_stored,
            SUM(nameplate_energy)::NUMERIC as total_cap
        FROM system_level_storage
    ),

    -- ------------------------------------------------------------------
    -- 5. CYCLE COUNTS (Source: System Cycle)
    -- ------------------------------------------------------------------
    cycle_calc AS (
        SELECT count(*)::BIGINT as cycle_count_today
        FROM tsdata.system_cycle c
        JOIN meta.vw_system s ON c.system_id = s.system_id
        WHERE c.start_time >= CURRENT_DATE
    )

    -- ------------------------------------------------------------------
    -- FINAL OUTPUT
    -- ------------------------------------------------------------------
    SELECT
        i.sys_count,
        i.str_count,
        a.active_sys_count,
        a.active_str_count,
        e.energy_today,
        e.energy_yesterday,
        ROUND(e.energy_7day_avg, 2),
        ROUND(f.total_stored, 2),
        CASE WHEN f.total_cap > 0 
             THEN ROUND((f.total_stored / f.total_cap) * 100, 2)
             ELSE 0 
        END::NUMERIC as fleet_soc,
        c.cycle_count_today
    FROM inventory_counts i
    CROSS JOIN active_aggregates a
    CROSS JOIN energy_calc e
    CROSS JOIN fleet_stats f
    CROSS JOIN cycle_calc c;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_realtime_summary() TO customer_role;
