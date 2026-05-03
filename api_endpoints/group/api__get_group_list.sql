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
