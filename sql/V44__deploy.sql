-- GENERATED from release/V44.txt. Do not edit it manually.

-- >>> api_endpoints/system/api__get_system_cycle_groups_summary.sql
DROP FUNCTION api.get_system_cycle_groups_summary(int4);

CREATE OR REPLACE FUNCTION api.get_system_cycle_groups_summary(in_cycle_id integer)
 RETURNS TABLE(system_id integer,
		system_name text,
		start_time timestamp with time zone, 
		end_time timestamp with time zone,
		total_charged_energy numeric, 
		total_discharged_energy numeric,
		efficiency numeric,
		total_charged_plateau_energy numeric, 
		total_discharged_plateau_energy numeric,
		plateau_energy_efficiency numeric,
		min_charging_duration_hours numeric,
		max_charging_duration_hours numeric,
		avg_charging_duration_hours numeric,
		min_discharging_duration_hours numeric,
		max_discharging_duration_hours numeric,
		avg_discharging_duration_hours numeric,
		string_count integer,
		avg_cycle_start_soc numeric, avg_cycle_end_soc numeric,
		nameplate_energy numeric,
		remaining_energy numeric,
		unused_energy numeric
		)

 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get the summary metrics for this cycle
	WITH cycle_string_data as (
		-- get the charge and discharge duration
		select sc.cycle_id, 
			min(sc.avg_charging_duration_hours) as min_charging_duration_hours, 
			max(sc.avg_charging_duration_hours) as max_charging_duration_hours, 
			avg(sc.avg_charging_duration_hours) as avg_charging_duration_hours, 
			min(sc.avg_discharging_duration_hours) as min_discharging_duration_hours,
			max(sc.avg_discharging_duration_hours) as max_discharging_duration_hours,
			avg(sc.avg_discharging_duration_hours) as avg_discharging_duration_hours
		FROM tsdata.string_cycle sc
		WHERE sc.cycle_id = in_cycle_id -- Filter by input in_cycle_id
		GROUP BY sc.cycle_id
	)
	select c.system_id, sy.system_name, c.start_time,c.end_time,
		c.energy_charged as total_charged_energy,
		c.energy_discharged as total_discharged_energy,
		ROUND(100.0 * c.efficiency, 2) as efficiency,
		--c.plateau_energy_charged as total_charged_plateau_energy,
		--c.plateau_energy_discharged as total_discharged_plateau_energy,
		--c.plateau_energy_efficiency,
		c.energy_charged as total_charged_plateau_energy,
		c.energy_discharged as total_discharged_plateau_energy,
		ROUND(100.0 * c.efficiency, 2) as plateau_energy_efficiency,
		scd.min_charging_duration_hours,
		scd.max_charging_duration_hours,
		scd.avg_charging_duration_hours,
		scd.min_discharging_duration_hours,
		scd.max_discharging_duration_hours,
		scd.avg_discharging_duration_hours,
		c.string_count,
		c.start_avg_soc as avg_cycle_start_soc,
		c.end_avg_soc as avg_cycle_end_soc,
		sy.nameplate_energy,
		sy.nameplate_energy * (c.start_avg_soc - c.end_avg_soc) as remaining_energy, --Remaining Energy = (End SoC - Start SoC) * system_nameplate_energy
		c.energy_charged - (c.energy_discharged + (sy.nameplate_energy * (c.start_avg_soc - c.end_avg_soc))) as unused_energy --Unused Energy = (Charge Energy) - (Discharge Energy + Remaining Energy)
	FROM tsdata.system_cycle c
	JOIN meta.vw_system sy ON c.system_id =sy.system_id
	INNER JOIN cycle_string_data scd ON scd.cycle_id = c.cycle_id
	WHERE c.cycle_id = in_cycle_id -- Filter by input in_cycle_id
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_cycle_groups_summary(int4) TO customer_role;

-- >>> api_endpoints/system/api__get_system_cycle_groups_list.sql
DROP FUNCTION api.get_system_cycle_groups_list(int4);

CREATE OR REPLACE FUNCTION api.get_system_cycle_groups_list(in_cycle_id integer)
 RETURNS TABLE(group_id integer, group_name text,
		total_charged_energy numeric, total_discharged_energy numeric, avg_efficiency numeric,
		min_cycle_charged_energy numeric, min_cycle_discharged_energy numeric,
		max_cycle_charged_energy numeric, max_cycle_discharged_energy numeric,
		min_efficiency numeric, max_efficiency numeric,
		total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, avg_plateau_energy_efficiency numeric,
		min_cycle_charged_plateau_energy numeric, min_cycle_discharged_plateau_energy numeric,
		max_cycle_charged_plateau_energy numeric, max_cycle_discharged_plateau_energy numeric,
		min_plateau_energy_efficiency numeric, max_plateau_energy_efficiency numeric,
		string_count bigint,
		start_avg_soc numeric, end_avg_soc numeric)

 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
	-- Get all the top groups for this cycle and it's corresponding metrics
	WITH RECURSIVE tree_path AS (
		-- Anchor member: Selects all top-level nodes (roots)
		SELECT
			gl.group_id,
			gl.parent_group_id,
			gl.group_id AS top_level_ancestor_group_id,
			gl.level_num,
			gl.group_type_id,
			gl.group_instance_label as group_instance
		FROM
			meta.group_levels gl
		inner join tsdata.system_cycle sc 
			on sc.system_id = gl.system_id
		inner join meta.vw_system s on s.system_id = sc.system_id
		WHERE
			gl.parent_group_id =0 and sc.cycle_id = in_cycle_id

		UNION ALL

		-- Recursive member: Finds children of the current level
		SELECT
			t.group_id,
			t.parent_group_id,
			tp.top_level_ancestor_group_id,
			t.level_num,
			tp.group_type_id,
			tp.group_instance
		FROM
			meta.group_levels t
		INNER JOIN
			tree_path tp ON t.parent_group_id = tp.group_id
	), leaf_groups as (
		SELECT
			*
		FROM
			tree_path
		where level_num = (select max(level_num) from tree_path)
	), group_string as (
		select g.top_level_ancestor_group_id as group_id, gt.group_name, g.group_instance, s.string_id 
		from meta.strings s 
	inner join leaf_groups g
	on g.group_id = s.group_id and s.logical_delete_ind=false
	inner join meta.group_types gt 
		on gt.group_type_id = g.group_type_id
	order by g.top_level_ancestor_group_id, s.string_id
	) select
			gs.group_id, 
			(rtrim(gs.group_name,'s')||' '|| LPAD(gs.group_instance::TEXT, 2, '0')) as group_name,
			sum(c.energy_charged) as total_charged_energy,
			sum(c.energy_discharged) as total_discharged_energy,
			ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
			min(c.energy_charged) as min_cycle_charged_energy,
			min(c.energy_discharged) as min_cycle_discharged_energy,
			max(c.energy_charged) as max_cycle_charged_energy,
			max(c.energy_discharged) as max_cycle_discharged_energy,
			ROUND(100.0 * min(c.efficiency), 2) as min_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_efficiency,
			--sum(c.plateau_energy_charged) as total_charged_plateau_energy,
			--sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
			--ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
			--min(c.plateau_energy_charged) as min_cycle_charged_plateau_energy,
			--min(c.plateau_energy_discharged) as min_cycle_discharged_plateau_energy,
			--max(c.plateau_energy_charged) as max_cycle_charged_plateau_energy,
			--max(c.plateau_energy_discharged) as max_cycle_discharged_plateau_energy,
			--ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_plateau_energy_efficiency,
			--ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_plateau_energy_efficiency,
			sum(c.energy_charged) as total_charged_plateau_energy,
			sum(c.energy_discharged) as total_discharged_plateau_energy,
			ROUND(100.0 * avg(c.efficiency), 2) as avg_plateau_energy_efficiency,
			min(c.energy_charged) as min_cycle_charged_plateau_energy,
			min(c.energy_discharged) as max_cycle_discharged_plateau_energy,
			max(c.energy_charged) as max_cycle_charged_plateau_energy,
			max(c.energy_discharged) as max_cycle_discharged_plateau_energy,
			ROUND(100.0 * min(c.efficiency), 2) as min_plateau_energy_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_plateau_energy_efficiency,
			count(c.string_id) as string_count,
			avg(c.start_avg_soc) as start_avg_soc,
			avg(c.end_avg_soc) as end_avg_soc
		from tsdata.string_cycle c
		inner join group_string gs
			on gs.string_id = c.string_id
			and c.cycle_id = in_cycle_id
		group by gs.group_id, gs.group_name, gs.group_instance
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_cycle_groups_list(int4) TO customer_role;
