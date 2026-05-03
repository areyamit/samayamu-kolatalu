DROP FUNCTION api.get_system_cycle_groups_summary(int4);

CREATE OR REPLACE FUNCTION api.get_system_cycle_groups_summary(in_cycle_id integer)
 RETURNS TABLE(system_id integer, system_name text, start_time timestamp with time zone, end_time timestamp with time zone, total_charged_energy numeric, total_discharged_energy numeric, efficiency numeric, total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, plateau_energy_efficiency numeric, min_charging_duration_hours numeric, max_charging_duration_hours numeric, avg_charging_duration_hours numeric, min_discharging_duration_hours numeric, max_discharging_duration_hours numeric, avg_discharging_duration_hours numeric, string_count integer, avg_cycle_start_soc numeric, avg_cycle_end_soc numeric, nameplate_energy numeric, remaining_energy numeric, unused_energy numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
SET timescaledb.enable_tiered_reads = on;

RETURN QUERY
-- Get the summary metrics for this cycle
	WITH cycle_string_data as (
		-- get the charge and discharge duration
		select sc.cycle_id, 
			 min(sc.total_charge_duration) as min_charging_duration_hours, 
	        max(sc.total_charge_duration) as max_charging_duration_hours, 
	        avg(sc.total_charge_duration) as avg_charging_duration_hours, 
	        min(sc.total_discharge_duration) as min_discharging_duration_hours,
	        max(sc.total_discharge_duration) as max_discharging_duration_hours,
	        avg(sc.total_discharge_duration) as avg_discharging_duration_hours
		FROM tsdata.string_cycle sc
		WHERE sc.cycle_id = in_cycle_id -- Filter by input in_cycle_id
		GROUP BY sc.cycle_id
	)
	select c.system_id, sy.system_name, c.start_time,c.end_time,
		c.energy_charged as total_charged_energy,
		c.energy_discharged as total_discharged_energy,
		ROUND(100.0 * c.efficiency, 2) as efficiency,
		c.plateau_energy_charged as total_charged_plateau_energy,
		c.plateau_energy_discharged as total_discharged_plateau_energy,
		ROUND(100.0 * c.plateau_energy_efficiency, 2) as plateau_energy_efficiency,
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
