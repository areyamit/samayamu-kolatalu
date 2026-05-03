-- GENERATED from release/V60.txt. Do not edit it manually.

-- >>> api_endpoints/group/api__get_group_summary.sql
DROP FUNCTION api.get_group_summary(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_group_summary(in_group_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, tz character DEFAULT 'America/New_York'::bpchar)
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
	select  distinct on (soh.step_id) soh.step_id, shh.clock_time , soh.voltage_mean_spread as soh_avg ,
			soh.voltage_max_spread as soh_max,soh.dvdt_max_min	as soh_min	 
	from  tsdata.soh_data soh  	
	join tsdata.step_data shh on shh.step_id=soh.step_id
	JOIN meta.strings sl ON sl.string_id = shh.string_id
	where 
		shh.clock_time between (NOW() - INTERVAL '1 days') AND NOW()
	order by soh.step_id, shh.clock_time desc 
),
-- Calculate SOH statistics
soh_data as(
	select Round(avg(soh_avg),2)  as avg_soh,Round(min(soh_min),2) as min_soh ,Round(max(soh_max),2) as max_soh
	from soh_latest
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



GRANT ALL ON FUNCTION api.get_group_summary(int4, timestamptz, timestamptz,bpchar) TO customer_role;
