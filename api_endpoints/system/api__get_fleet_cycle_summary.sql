DROP FUNCTION api.get_fleet_cycle_summary(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_cycle_summary(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(total_charged_energy numeric, total_discharged_energy numeric, avg_efficiency numeric, total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, avg_plateau_energy_efficiency numeric, avg_temperature numeric, avg_charging_duration_hours numeric, avg_discharging_duration_hours numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
SET timescaledb.enable_tiered_reads = on;
RETURN QUERY

-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH temp_data as (
		select s.system_id,  avg((CAST(temp01 as BIGINT)+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
			temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
			temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28) as avg_temp 
		from tsdata.temperature_data t 
		inner join meta.strings s 
			on s.string_id  = t.string_id 
		where t.clock_time >= in_start_date and t.clock_time <= in_end_date
		group by s.system_id 
	), duration_data as (
		select sc2.system_id, 
			avg(sc.total_charge_duration) as avg_charging_duration_hours,
        	avg(sc.total_discharge_duration) as avg_discharging_duration_hours 
		from tsdata.string_cycle sc  
		inner join meta.strings s 
			on s.string_id  = sc.string_id
		inner join tsdata.system_cycle sc2 
			on sc2.cycle_id = sc.cycle_id 
		inner join meta.vw_system sy
			on sy.system_id = sc2.system_id 
		where sc2.start_time >= in_start_date and sc2.end_time <= in_end_date
		group by sc2.system_id 
	)
	select sum(c.energy_charged) as total_charged_energy, 
		sum(c.energy_discharged) as total_discharged_energy,
		ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
		sum(c.plateau_energy_charged) as total_charged_plateau_energy, 
		sum(c.plateau_energy_discharged) as total_discharged_plateau_energy, 
		ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
		avg(td.avg_temp) as avg_temperature,
		avg(dd.avg_charging_duration_hours) as avg_charging_duration_hours,
		avg(dd.avg_discharging_duration_hours) as avg_discharging_duration_hours
	FROM tsdata.system_cycle c
	INNER JOIN temp_data td ON td.system_id = c.system_id
	INNER JOIN duration_data dd ON dd.system_id = c.system_id
	WHERE c.start_time >= in_start_date AND c.end_time <= in_end_date
;
END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_cycle_summary(timestamptz, timestamptz) TO customer_role;
