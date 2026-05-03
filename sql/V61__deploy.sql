-- GENERATED from release/V61.txt. Do not edit it manually.

-- >>> api_endpoints/customer/api__get_system_list.sql
 DROP FUNCTION api.get_system_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_system_list(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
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
		where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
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
			(sum(CASE WHEN sd.step_type_id=3 THEN sd.energy_sum ELSE 0 END))::numeric AS global_discharge_energy, -- Sum discharge energy
			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))::numeric AS global_charge_energy, -- Sum charge energy
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration		-- Total duration across all steps
		from  string_list stl
		join tsdata.step_hourly sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND in_end_date
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Get latest power readings for each string (data in last 15 minutes)
string_latest as (
		SELECT distinct on (spm.string_id) spm.string_id, spm.string_current_avg, spm.bucket, sls.system_id   -- Most recent reading per string
		FROM tsdata.string_power_minute spm
		JOIN string_list sls ON sls.string_id = spm.string_id
		where spm.bucket between  (NOW() - INTERVAL '1 days' ) AND NOW()
		order by spm.string_id, spm.bucket desc
),
-- Determine system status based on data availability (data in last 15 minutes)
system_status AS (
    	SELECT  stl.system_id,
        CASE
            WHEN MAX(stl.bucket) >= (NOW() - INTERVAL '15 minutes') THEN 'online' -- Data received in last 15 minutes
            ELSE 'Offline' -- No data in last 15 minutes
        END AS status
    	FROM string_latest stl
    	GROUP BY stl.system_id
)
-- Final output combining all metrics
select
    vc.customer_name,
    sys.system_id,
    sys.system_name,
    coalesce(strc.string_count,0) as string_count,
    round(coalesce(sd.global_charge_energy,0),2) as sum_charge_energy,
    round(coalesce(sd.global_discharge_energy,0),2) as sum_discharge_energy,
    round(coalesce(sd.avg_duration,0),2) as avg_duration,
    round(coalesce(soc.avg_soc,0),2) as avg_soc,
    coalesce(ss.status,'Offline') as status
from meta.vw_system sys
join meta.vw_customer vc on vc.customer_id = sys.customer_id
left join step_data sd on sd.system_id = sys.system_id
left join system_status ss on ss.system_id = sys.system_id
left join agg_soc_data soc on soc.system_id = sys.system_id
left join str_count strc on strc.system_id = sys.system_id
where sys.customer_id = in_customer_id
;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_list(int4, timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/group/api__get_group_list.sql
DROP FUNCTION api.get_group_list(int4, int4, timestamptz, timestamptz,bpchar);

CREATE OR REPLACE FUNCTION api.get_group_list(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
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
	WHERE str.logical_delete_ind = false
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
	select (sum(CASE WHEN sd.step_type_id = 3 THEN sd.energy_sum ELSE 0 END))::numeric AS global_discharge_energy,
		   (sum(CASE WHEN sd.step_type_id = 2 THEN sd.energy_sum ELSE 0 END))::numeric AS global_charge_energy,l1_group_id
	from grp_hierarchy gh 
	join tsdata.step_hourly sd on gh.string_id=sd.string_id
	where sd.bucket BETWEEN in_start_date AND in_end_date
	group by l1_group_id
),

step_latest as(
	-- Get latest power measurements for each string
	SELECT  distinct on (sh.string_id) sh.string_id, sh.bucket,sh.string_power,sh.string_current_avg,gh.l1_group_id
    FROM tsdata.string_power_minute sh
    JOIN grp_hierarchy gh ON gh.string_id = sh.string_id
    where sh.bucket BETWEEN (NOW() - INTERVAL '1 days') AND NOW()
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
	where tdh.bucket BETWEEN (NOW() - INTERVAL '1 days') AND NOW()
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
	where tdh.bucket BETWEEN (NOW() - INTERVAL '1 days') AND NOW()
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
		soh.clock_time BETWEEN (NOW() - INTERVAL '1 days') AND NOW()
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


GRANT ALL ON FUNCTION api.get_group_list(int4, int4, timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/group/api__get_group_summary.sql
DROP FUNCTION api.get_group_summary(int4, timestamptz, timestamptz,bpchar);

CREATE OR REPLACE FUNCTION api.get_group_summary(in_group_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_string bigint, count_child bigint, child_group_name text, avg_discharge_energy numeric, avg_charge_energy numeric, charge_power numeric, discharge_power numeric, rest_power numeric, sum_power numeric, avg_temp numeric, min_temp numeric, max_temp numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Recursive CTE to find all child groups in a hierarchy
with recursive all_group_children as (
	-- Base case: Start with the input group and check if it's a leaf node
	select g.group_id, g.system_id, g.parent_group_id, g.level_num,  g.group_type_id,
	-- Determine if current group is at deepest hierarchy level
	case when s.max_level_num=g.level_num then true else false end as is_leaf
	from meta.group_levels g
	join meta.vw_system  s on s.system_id = g.system_id  -- Get system's max depth
	where g.group_id = in_group_id AND g.logical_delete_ind = FALSE  -- Start from specified group, honor logical delete
	union
	-- Recursive case: Find all child groups
	select g.group_id, g.system_id, g.parent_group_id, g.level_num, g.group_type_id , 
	case when s.max_level_num=g.level_num then true else false end as is_leaf 
	from meta.group_levels g
	join all_group_children p on p.group_id = g.parent_group_id   -- Hierarchy traversal
	join meta.vw_system  s on s.system_id = g.system_id
	where g.logical_delete_ind = FALSE  -- Honor logical delete in recursive case
),
-- Get all strings belonging to groups in the hierarchy
string_list as(
	select * from all_group_children agc
	join meta.vw_string str on str.group_id = agc.group_id  -- Link groups to physical strings
),
-- Check if input group is a leaf node
leaf as(
	select agc.is_leaf from all_group_children agc
	where agc.group_id=in_group_id
),
-- Count total strings in the hierarchy
string_count as(
	select count(*) as string_count from string_list
),
-- Calculate child group count or string count based on leaf status
group_count AS (
     SELECT 
        CASE 
		-- If leaf node, use string count instead of child groups
            WHEN (SELECT lef.is_leaf FROM leaf lef) THEN (Select strc.string_count from string_count strc)  -- If it's a leaf, child count is 0
            ELSE COUNT(*)   -- Normal child group count
        END AS child_count,
        CASE 
			-- Label as 'String' for leaf nodes
            WHEN (SELECT lef.is_leaf FROM leaf lef) THEN 'String'  -- No child groups for a leaf
            ELSE gt.group_name   -- Use actual group type name
        END AS child_group_name
    FROM all_group_children p
	LEFT join meta.group_levels gl on p.group_id=gl.parent_group_id  -- Find children
    left JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id  -- Get type names
    WHERE p.group_id = in_group_id
    GROUP BY p.group_id,gt.group_name
),
-- Calculate total energy metrics (step_hourly stores values in Wh, no conversion needed)
tot_energy as( 
	select (sum(CASE WHEN sh.step_type_id = 3 THEN sh.energy_sum ELSE 0 END))::numeric AS global_discharge_energy,
		   (sum(CASE WHEN sh.step_type_id = 2 THEN sh.energy_sum ELSE 0 END))::numeric AS global_charge_energy
	from string_list sl 
	join tsdata.step_hourly sh on sl.string_id=sh.string_id
	where sh.bucket between in_start_date AND in_end_date
), 
-- Get latest power readings for each string
step_latest as(
	SELECT  distinct on (sh.string_id) sh.string_id, sh.bucket,sh.string_power  -- Get most recent record per string
    FROM tsdata.string_power_minute sh
    JOIN string_list sl ON sl.string_id = sh.string_id
    where sh.bucket between (NOW() - INTERVAL '1 days') AND NOW()
	order by sh.string_id, sh.bucket desc					
),
-- Aggregate power metrics (kW conversion)
grp_pwr as (
	select 
 		sum(CASE WHEN string_power > 0 THEN (string_power/1000) ELSE 0 END)::numeric AS discharge_power,
		sum(CASE WHEN string_power < 0 THEN (string_power/1000) ELSE 0 END)::numeric AS charge_power,
		sum(CASE WHEN string_power = 0 THEN (string_power/1000) ELSE 0 END)::numeric AS rest_power,
		Round(sum(string_power/1000),2) ::numeric as sum_power
	from step_latest 
),
-- Get latest temperature readings
temp_latest as(
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max	-- Most recent temp per string			 
	from string_list strlist
	join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
	where tdh.bucket between (NOW() - INTERVAL '1 days') AND NOW()
	order by tdh.string_id, tdh.bucket desc  
),
-- Calculate temperature statistics
temp_data as(
	select Round(avg(temp_avg),2)  as avg_temp,Round(min(temp_min),2) as min_temp ,Round(max(temp_max),2) as max_temp
	from temp_latest
),
-- Get latest State of Charge (SOC) readings
soc_latest as(
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max		 
	from  tsdata.soc_data_minute_avg tdh  
	JOIN string_list sl ON sl.string_id = tdh.string_id
	where tdh.bucket between (NOW() - INTERVAL '1 days') AND NOW()
	order by tdh.string_id, tdh.bucket desc 
),
-- Calculate SOC statistics
soc_data as(
	select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as mini_soc ,Round(max(soc_max),2) as maxum_soc
	from soc_latest
),
-- Get latest State of Health (SOH) readings
soh_latest as(
	select  distinct on (soh.string_id) soh.string_id, soh.clock_time , 
	(CASE WHEN soh.string_soh = 0 THEN 100 ELSE 0 END) as soh_latest 
	from  tsdata.step_soh_data soh  	
	JOIN string_list sl ON sl.string_id = soh.string_id
	where  soh.clock_time between (in_end_date - INTERVAL '1 days' ) and in_end_date 
	order by soh.string_id, soh.clock_time desc 
),
-- Calculate SOH statistics
soh_data as(
	select 0.0  as avg_soh, 0.0 as min_soh ,0.0 as max_soh
)
-- Final aggregated output
select 	sc.string_count,gc.child_count,gc.child_group_name ,Round(te.global_discharge_energy,2),Round(te.global_charge_energy,2),
		Round(grpp.charge_power,2),Round(grpp.discharge_power,2),Round(grpp.rest_power,2),Round(grpp.sum_power,2),tmpd.avg_temp,tmpd.min_temp,
		tmpd.max_temp,socd.average_soc,socd.mini_soc,socd.maxum_soc,sohd.avg_soh,sohd.min_soh,sohd.max_soh,lf.is_leaf
from 
		string_count sc ,group_count gc,tot_energy te,grp_pwr grpp,temp_data tmpd,soc_data socd,soh_data sohd,leaf lf;


 END;
$function$
;




GRANT ALL ON FUNCTION api.get_group_summary(int4, timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_list.sql
-- DROP FUNCTION api.get_fleet_list( date,  date);

CREATE OR REPLACE FUNCTION api.get_fleet_list(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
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
		where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
		order by tdh.string_id, tdh.bucket desc
),
-- System-level SOC averages
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data socd
		group by socd.system_id
),
-- Energy step data aggregated to kWh
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS global_discharge_energy,
			sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS global_charge_energy,
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration
		from  string_list stl
		join tsdata.step_hourly sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND in_end_date
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Latest data readings for status determination (data in last 15 minutes)
string_latest as (
		select distinct on (spmm.string_id) spmm.string_id, spmm.bucket,spmm.string_current_avg,strl.system_id
		from string_list strl
		join tsdata.string_power_minute spmm   on strl.string_id=spmm.string_id
		where spmm.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
		order by spmm.string_id, spmm.bucket desc
),
-- System status based on data availability (data in last 15 minutes)
system_status AS (
    	SELECT strl.system_id,
				CASE
            WHEN MAX(strl.bucket) >= (NOW() - INTERVAL '15 minutes') THEN 'online'  -- Data received in last 15 minutes
            ELSE 'Offline'   -- No data in last 15 minutes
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


GRANT ALL ON FUNCTION api.get_fleet_list(timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/overview/api__get_fleet_summary.sql
-- DROP FUNCTION api.get_fleet_summary(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_summary(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_customer bigint, count_system bigint, sum_nameplate numeric, global_discharge_energy numeric, global_charge_energy numeric, average_discharge_duration numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric, min_temperature numeric, min_temperature_system_id integer, max_temperature numeric, max_temperature_system_id integer, avg_temperature numeric, total_strings bigint, online_strings bigint, active_strings bigint, cycle_count bigint, avg_efficiency numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
		RETURN QUERY 
		-- Count total number of systems
		with customer_count as (		
				select count(*) as customer_count from meta.vw_customer 
			),
			-- Count total number of systems
			system_count as (
				select count(*) as system_count from meta.vw_system	
			),
			-- Get total nameplate energy for all systems
			nameplate_sum as (
				SELECT sum(s.nameplate_energy) AS total_nameplateenergy
   				FROM meta.vw_system s
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
			step_data as (
				select (sum(sd.energy_sum))/1000::numeric AS global_discharge_energy,
					   Round(AVG(sd.avg_duration),2)::numeric AS global_discharge_duration,
					   ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 4 AND avg_duration< 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 6 AND avg_duration<10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10
				from  meta.vw_string s 
				join tsdata.step_hourly sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
				where sd.step_type_id=3  and sd.bucket between in_start_date AND in_end_date
			),
			step_data_chr as (
				select 
		   			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
		   			SUM(ABS(avg_duration))::bigint  as total_duration
				from  meta.vw_string s
				join tsdata.step_hourly sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
				where sd.bucket between in_start_date AND in_end_date
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_data as (
				
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max,str.system_id
				from meta.vw_string str
				join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
 				JOIN meta.vw_system s ON str.system_id =s.system_id
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
			),
			str_energy as(
				select (avg(soc_avg)*s.nameplate_energy )/100 as stored_energy
				from soc_data sc
				JOIN meta.vw_system s ON sc.system_id =s.system_id 
				group by sc.system_id,s.nameplate_energy 
			),
			avg_storedenergy as(
			select round(sum(stored_energy),2) as total_stored_energy from str_energy
			),
			-- Aggregate SOC metrics across all strings
			agg_soc_data as (
				select Round(avg(soc_avg),2)  as avg_soc,Round(min(soc_min),2) as min_soc,Round(max(soc_max),2) as max_soc 
					   --,Round(avg(stored_energy),2) as total_stored_energy
				from soc_data
			),
			/*-- Get latest State of Charge (SOH) data for each string
			soh_latest as(
					select  distinct on (soh.string_id) soh.string_id, soh.clock_time , 
					(CASE WHEN soh.string_soh = 0 THEN 100 ELSE 0 END) as soh_latest 
						from  tsdata.step_soh_data soh  
					JOIN meta.vw_string sl ON sl.string_id = soh.string_id
					where 
						soh.clock_time between (in_end_date - INTERVAL '1 days' ) and in_end_date 
					order by soh.string_id, soh.clock_time desc 
			),
			-- Aggregate SOH metrics across all strings
			soh_data as(
					select Round(avg(soh_latest),2)  as avg_soh,Round(min(soh_latest),2) as min_soh ,Round(max(soh_latest),2) as max_soh
					from soh_latest
			)*/
			
			soh_data as(
					select 0.0  as avg_soh, 0.0 as min_soh ,0.0 as max_soh
					
			),
			-- String count
			total_strings AS (
			    SELECT COUNT(*) AS total_strings
			    FROM meta.vw_string
			),

			online_strings AS (
			    SELECT COUNT(DISTINCT sp.string_id) AS online_strings
			    FROM meta.vw_string s
			    JOIN tsdata.string_power_minute sp 
			         ON s.string_id = sp.string_id
			    WHERE sp.bucket >= NOW() - INTERVAL '15 minutes'
			),
			active_strings AS (
			    SELECT COUNT(DISTINCT sp.string_id) AS active_strings
			    FROM meta.vw_string s
			    JOIN tsdata.string_power_minute sp 
			         ON s.string_id = sp.string_id
			    WHERE sp.bucket >= NOW() - INTERVAL '15 minutes'
			      AND sp.string_current_avg IS NOT NULL
			      AND sp.string_current_avg <> 0
			),
			cycle_data AS (
			    SELECT 
			        COUNT(*)::bigint           AS cycle_count,
			        ROUND(AVG(sc.efficiency),2)::numeric AS avg_efficiency
			    FROM tsdata.system_cycle sc
			    JOIN meta.vw_system s 
			         ON sc.system_id = s.system_id
			    WHERE sc.start_time BETWEEN in_start_date AND in_end_date
			      AND sc.completed = TRUE
			),


			-- Latest temperature for each string
temp_latest AS (
    SELECT DISTINCT ON (td.string_id)
        td.string_id,
        td.bucket,
        td.temp_avg,
        td.temp_min,
        td.temp_max,
        str.system_id
    FROM meta.vw_string str
    JOIN tsdata.temperature_data_minute td 
        ON str.string_id = td.string_id
    WHERE td.bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
    ORDER BY td.string_id, td.bucket DESC
),

-- Snapshot min & max temperature across strings
-- Snapshot min & max temperature across strings
temp_agg AS (
    SELECT 
        MIN(temp_min) AS min_temperature,
        MAX(temp_max) AS max_temperature
    FROM temp_latest
),

-- System with lowest latest temperature
temp_min_system AS (
    SELECT 
        t.system_id AS min_temperature_system_id
    FROM temp_latest t
    ORDER BY t.temp_min ASC, t.bucket DESC
    LIMIT 1
),

-- System with highest latest temperature
temp_max_system AS (
    SELECT 
        t.system_id AS max_temperature_system_id
    FROM temp_latest t
    ORDER BY t.temp_max DESC, t.bucket DESC
    LIMIT 1
),

temp_avg_data AS (
    SELECT ROUND(AVG(temp_avg), 2) AS avg_temperature
    FROM temp_latest
)

			
			-- Final aggregated output combining all metrics
	      SELECT
    cc.customer_count        AS count_customer,
    sc.system_count          AS count_system,
    ns.total_nameplateenergy AS sum_nameplate,

    ROUND(sd.global_discharge_energy, 2) AS global_discharge_energy,
    ROUND(stpc.global_charge_energy, 2)  AS global_charge_energy,

    sd.global_discharge_duration          AS average_discharge_duration,
    sd.percent_less_than_4,
    sd.percent_between_4_and_6,
    sd.percent_between_6_and_10,
    sd.percent_greater_than_10,

    stpc.total_duration       AS global_run_time_hours,
    seer.total_stored_energy,

    asd.avg_soc,
    asd.min_soc,
    asd.max_soc,

    sohd.avg_soh,
    sohd.min_soh,
    sohd.max_soh,

    COALESCE(tagg.min_temperature, 0)::numeric AS min_temperature,
    tmins.min_temperature_system_id,

    COALESCE(tagg.max_temperature, 0)::numeric AS max_temperature,
    tmaxs.max_temperature_system_id,

    COALESCE(tavg.avg_temperature, 0)::numeric AS avg_temperature,
	ts.total_strings,
	os.online_strings,
	ac.active_strings,
	cd.cycle_count,
	cd.avg_efficiency


	

FROM (SELECT 1) base
LEFT JOIN customer_count      cc   ON true
LEFT JOIN system_count        sc   ON true
LEFT JOIN nameplate_sum       ns   ON true
LEFT JOIN step_data           sd   ON true
LEFT JOIN step_data_chr       stpc ON true
LEFT JOIN avg_storedenergy    seer ON true
LEFT JOIN agg_soc_data        asd  ON true
LEFT JOIN soh_data            sohd ON true
LEFT JOIN temp_agg            tagg ON true
LEFT JOIN temp_min_system     tmins ON true
LEFT JOIN temp_max_system     tmaxs ON true
LEFT JOIN temp_avg_data       tavg ON true
LEFT JOIN total_strings   ts  ON true
LEFT JOIN online_strings  os  ON true
LEFT JOIN active_strings  ac  ON true
LEFT JOIN cycle_data cd ON true;

 END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_summary(timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/system/api__get_system_summary.sql
-- DROP FUNCTION api.get_system_summary(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_system_summary(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_child bigint, child_group_name text, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_events bigint, count_string_charging bigint, count_string_discharging bigint, system_status text, connection_status text, min_temperature numeric, min_temperature_string integer, max_temperature numeric, max_temperature_string integer, avg_temperature numeric, last_data_entry timestamp with time zone, count_string_online bigint, cycle_count bigint, avg_efficiency numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
WITH
-- =====================================================
-- System
-- =====================================================
system_strings AS (
    SELECT string_id
    FROM meta.vw_string
    WHERE system_id = in_system_id
),

string_count AS (
    SELECT COUNT(*)::bigint AS string_count FROM system_strings
),

group_count AS (
    SELECT COUNT(*)::bigint AS child_count, gt.group_name
    FROM meta.group_levels p
    JOIN meta.group_types gt ON gt.group_type_id = p.group_type_id
    WHERE p.level_num = 1
      AND p.system_id = in_system_id
      AND p.logical_delete_ind = false
    GROUP BY gt.group_name
),

nameplate_sum AS (
    SELECT SUM(nameplate_energy) AS total_nameplate_energy
    FROM meta.vw_system
    WHERE system_id = in_system_id
),

-- =====================================================
-- latest POWER per string
-- =====================================================
latest_power AS (
    SELECT
        ss.string_id,
        p.string_current_avg,
        p.string_power,
        p.bucket
    FROM system_strings ss
    JOIN LATERAL (
        SELECT string_current_avg, string_power, bucket
        FROM tsdata.string_power_minute p
        WHERE p.string_id = ss.string_id
          AND p.bucket >= now() - interval '30 minutes'
        ORDER BY p.bucket DESC
        LIMIT 1
    ) p ON true
),

string_power_stats AS (
    SELECT
        COUNT(*) FILTER (WHERE string_current_avg <> 0) AS string_active_count,
        COUNT(*) FILTER (WHERE string_current_avg = 0)  AS string_inactive_count,
        COUNT(*) FILTER (WHERE string_power < 0)         AS count_string_charging,
        COUNT(*) FILTER (WHERE string_power > 0)         AS count_string_discharging
    FROM latest_power
),

-- =====================================================
-- latest SOC per string
-- =====================================================
latest_soc AS (
    SELECT
        ss.string_id,
        s.soc_avg,
        s.soc_min,
        s.soc_max
    FROM system_strings ss
    JOIN LATERAL (
        SELECT soc_avg, soc_min, soc_max
        FROM tsdata.soc_data_minute_avg s
        WHERE s.string_id = ss.string_id
          AND s.bucket BETWEEN NOW() - INTERVAL '1 day' AND NOW()
        ORDER BY s.bucket DESC
        LIMIT 1
    ) s ON true
),

soc_agg AS (
    SELECT
        ROUND(AVG(s.soc_avg),2) AS avg_soc,
        ROUND(MIN(s.soc_min),2) AS min_soc,
        ROUND(MAX(s.soc_max),2) AS max_soc,
        ROUND(AVG((sys.nameplate_energy * s.soc_avg)/100),2) AS total_stored_energy
    FROM latest_soc s
    JOIN meta.vw_system sys ON sys.system_id = in_system_id
),

-- =====================================================
-- latest TEMPERATURE per string
-- =====================================================
latest_temp AS (
    SELECT
        ss.string_id,
        t.temp_avg,
        t.temp_min,
        t.temp_max,
        t.bucket
    FROM system_strings ss
    JOIN LATERAL (
        SELECT temp_avg, temp_min, temp_max, bucket
        FROM tsdata.temperature_data_minute t
        WHERE t.string_id = ss.string_id
          AND t.bucket >= now() - interval '1 day'
        ORDER BY t.bucket DESC
        LIMIT 1
    ) t ON true
),

temp_agg AS (
    SELECT
        MIN(temp_min)::numeric AS min_temperature,
        MAX(temp_max)::numeric AS max_temperature,
        ROUND(AVG(temp_avg),2) AS avg_temperature
    FROM latest_temp
),

temp_min_string AS (
    SELECT string_id FROM latest_temp ORDER BY temp_min, bucket DESC LIMIT 1
),

temp_max_string AS (
    SELECT string_id FROM latest_temp ORDER BY temp_max DESC, bucket DESC LIMIT 1
),

-- =====================================================
-- Step data
-- =====================================================
step_data AS (
    SELECT
        SUM(CASE WHEN step_type_id = 3 THEN energy_sum END) / 1000 AS global_discharge_energy,
        SUM(CASE WHEN step_type_id = 2 THEN energy_sum END) / 1000 AS global_charge_energy,
        ROUND(AVG(CASE WHEN step_type_id = 3 THEN avg_duration END),2) AS global_discharge_duration,
        SUM(ABS(avg_duration))::bigint AS total_duration,
        COUNT(*) FILTER (WHERE step_type_id = 3) AS total_cycles,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration < 4) AS c_lt_4,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration BETWEEN 4 AND 6) AS c_4_6,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration BETWEEN 6 AND 10) AS c_6_10,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration >= 10) AS c_gt_10
    FROM tsdata.step_hourly sd
    JOIN system_strings ss ON ss.string_id = sd.string_id
    WHERE sd.bucket BETWEEN in_start_date AND in_end_date
),

-- =====================================================
-- Events
-- =====================================================
event_counts AS (
    SELECT
        SUM((et.severity = 1)::int)::bigint AS fault_count,
        SUM((et.severity = 2)::int)::bigint AS warning_count
    FROM tsdata.event_data e
    JOIN meta.event_types et ON et.event_type_id = e.event_type_id
    JOIN system_strings ss ON ss.string_id = e.string_id
),

-- =====================================================
-- Last data timestamp
-- =====================================================
last_data_entry AS (
    SELECT MAX(bucket) AS last_entry
    FROM (
        SELECT bucket FROM latest_power
        UNION ALL
        SELECT bucket FROM latest_temp
    ) x
),
online_strings AS (
    SELECT COUNT(*)::bigint AS online_string_count
    FROM latest_power
    WHERE bucket >= NOW() - interval '15 minutes'
),
cycle_data AS (
    SELECT 
        COUNT(*)::bigint            AS cycle_count,
        ROUND(AVG(sc.efficiency),2) AS avg_efficiency
    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date
)

-- =====================================================
-- SELECT
-- =====================================================
SELECT
    gc.child_count,
    gc.group_name,
    sc.string_count,
    sps.string_active_count,
    sps.string_inactive_count,
    ns.total_nameplate_energy,
    soc.total_stored_energy,
    soc.avg_soc,
    soc.min_soc,
    soc.max_soc,
    ROUND(stp.global_discharge_energy,2),
    ROUND(stp.global_charge_energy,2),
    ROUND(100.0 * stp.c_lt_4  / NULLIF(stp.total_cycles,0),2),
    ROUND(100.0 * stp.c_4_6   / NULLIF(stp.total_cycles,0),2),
    ROUND(100.0 * stp.c_6_10  / NULLIF(stp.total_cycles,0),2),
    ROUND(100.0 * stp.c_gt_10 / NULLIF(stp.total_cycles,0),2),
    stp.total_duration,
    stp.global_discharge_duration,
    ev.fault_count,
    ev.warning_count,
    COALESCE(ev.fault_count + ev.warning_count,0),
    CASE WHEN lde.last_entry < now() - interval '15 minutes' THEN 0 ELSE sps.count_string_charging END,
    CASE WHEN lde.last_entry < now() - interval '15 minutes' THEN 0 ELSE sps.count_string_discharging END,
    CASE
        WHEN lde.last_entry < now() - interval '15 minutes' THEN 'Unknown'
        WHEN sps.count_string_charging > sps.count_string_discharging THEN 'Charging'
        WHEN sps.count_string_charging < sps.count_string_discharging THEN 'Discharging'
        ELSE 'Resting'
    END,
    CASE
        WHEN lde.last_entry > now() - interval '15 minutes' THEN 'Online'
        ELSE 'Offline'
    END,
    ta.min_temperature,
    tmin.string_id,
    ta.max_temperature,
    tmax.string_id,
    ta.avg_temperature,
    lde.last_entry,
  os.online_string_count,
    cd.cycle_count,
    cd.avg_efficiency
FROM (SELECT 1) base
LEFT JOIN group_count gc ON true
LEFT JOIN string_count sc ON true
LEFT JOIN nameplate_sum ns ON true
LEFT JOIN soc_agg soc ON true
LEFT JOIN string_power_stats sps ON true
LEFT JOIN step_data stp ON true
LEFT JOIN event_counts ev ON true
LEFT JOIN temp_agg ta ON true
LEFT JOIN temp_min_string tmin ON true
LEFT JOIN temp_max_string tmax ON true
LEFT JOIN last_data_entry lde ON true
LEFT JOIN online_strings os ON true
LEFT JOIN cycle_data cd ON true;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_summary(int4, timestamptz, timestamptz) TO customer_role;
