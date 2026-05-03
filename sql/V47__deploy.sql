-- GENERATED from release/V47.txt. Do not edit it manually.

-- >>> api_endpoints/system/api__get_fleet_cycle_list.sql
-- DROP FUNCTION api.get_fleet_cycle_list(timestamptz, timestamptz);
CREATE OR REPLACE FUNCTION api.get_fleet_cycle_list(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(system_id integer, system_name text, customer_id integer, customer_name text, "state" varchar(3), cycle_count bigint,
		total_charged_energy numeric, total_discharged_energy numeric, 
		total_discharged_energy_per_pbu numeric,
		min_efficiency numeric,
		max_efficiency numeric,
		avg_efficiency numeric,
		total_charged_plateau_energy numeric, 
		total_discharged_plateau_energy numeric,
		total_discharged_plateau_energy_per_pbu numeric,
		min_plateau_energy_efficiency numeric,
		max_plateau_energy_efficiency numeric,
		avg_plateau_energy_efficiency numeric,
		avg_string_count numeric,
		min_temperature numeric,
		max_temperature numeric,
		avg_temperature numeric,
		min_charging_duration_hours numeric,
		max_charging_duration_hours numeric,
		avg_charging_duration_hours numeric,
		min_discharging_duration_hours numeric,
		max_discharging_duration_hours numeric,
		avg_discharging_duration_hours numeric
		)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH string_avg_temp as (
		select ss.system_id, ss.string_id, (temp01+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
			temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
			temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28.0 as avg_temp 
		from tsdata.temperature_data t 
		inner join meta.strings ss 
			on ss.string_id  = t.string_id 
		where t.clock_time >= in_start_date and t.clock_time <= in_end_date
	), temp_data as (
		select t2.system_id, 
			avg(avg_temp) as avg_temp,
			min(avg_temp) as min_temp,
			max(avg_temp) as max_temp
		from string_avg_temp t2
		group by t2.system_id
	), duration_data as (
		select sc2.system_id, 
			min(sc.avg_charging_duration_hours) as min_charging_duration_hours,
			max(sc.avg_charging_duration_hours) as max_charging_duration_hours,
			avg(sc.avg_charging_duration_hours) as avg_charging_duration_hours,
			min(sc.avg_discharging_duration_hours) as min_discharging_duration_hours,
			max(sc.avg_discharging_duration_hours) as max_discharging_duration_hours,
			avg(sc.avg_discharging_duration_hours) as avg_discharging_duration_hours
		from tsdata.string_cycle sc  
		inner join meta.strings s 
			on s.string_id  = sc.string_id
		inner join tsdata.system_cycle sc2 
			on sc2.cycle_id = sc.cycle_id 
		inner join meta.vw_system sy
			on sy.system_id = sc2.system_id 
		where sc2.start_time >= in_start_date and sc2.end_time <= in_end_date
		group by sc2.system_id 
	), system_cycle_data as (
		select s1.system_id, s1.system_name, 
			s1.customer_id, cust.customer_name,
			s1.state,
			count(c.cycle_id) as cycle_count, 
			sum(c.energy_charged) as total_charged_energy, 
			sum(c.energy_discharged) as total_discharged_energy, 
			CASE
				WHEN sum(c.string_count * 28) = 0 THEN 0
				ELSE sum(c.energy_discharged)/sum((c.string_count * 28))
			END AS total_discharged_energy_per_pbu,
			ROUND(100.0 * min(c.efficiency), 2) as min_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_efficiency,
			ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
			--sum(c.plateau_energy_charged) as total_charged_plateau_energy, 
			--sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
			--sum(c.plateau_energy_discharged)/sum((c.string_count * 28)) as total_discharged_plateau_energy_per_pbu, 
			--ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_plateau_energy_efficiency,
			--ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_plateau_energy_efficiency,
			--ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
			sum(c.energy_charged) as total_charged_plateau_energy, 
			sum(c.energy_discharged) as total_discharged_plateau_energy, 
			CASE
				WHEN sum(c.string_count * 28) = 0 THEN 0
				ELSE sum(c.energy_discharged)/sum((c.string_count * 28))
			END AS total_discharged_plateau_energy_per_pbu,
			ROUND(100.0 * min(c.efficiency), 2) as min_plateau_energy_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_plateau_energy_efficiency,
			ROUND(100.0 * avg(c.efficiency), 2) as avg_plateau_energy_efficiency,
			avg(c.string_count) as avg_string_count
		FROM tsdata.system_cycle c
		JOIN meta.vw_system s1 ON c.system_id =s1.system_id
		inner join meta.customers cust ON cust.customer_id = s1.customer_id
		WHERE c.start_time >= in_start_date AND c.end_time <= in_end_date
		GROUP BY s1.system_id, s1.system_name, s1.state, s1.customer_id, cust.customer_name
	)
	select s.system_id, s.system_name, 
		s.customer_id, s.customer_name,
		s.state,
		s.cycle_count, 
		s.total_charged_energy, 
		s.total_discharged_energy, 
		s.total_discharged_energy_per_pbu, 
		s.min_efficiency,
		s.max_efficiency,
		s.avg_efficiency,
		s.total_charged_plateau_energy, 
		s.total_discharged_plateau_energy,
		s.total_discharged_plateau_energy_per_pbu, 
		s.min_plateau_energy_efficiency,
		s.max_plateau_energy_efficiency,
		s.avg_plateau_energy_efficiency,
		s.avg_string_count,
		td.min_temp as min_temperature,
		td.max_temp as max_temperature,
		td.avg_temp as avg_temperature,
		dd.min_charging_duration_hours,
		dd.max_charging_duration_hours,
		dd.avg_charging_duration_hours,
		dd.min_discharging_duration_hours,
		dd.max_discharging_duration_hours,
		dd.avg_discharging_duration_hours
	FROM system_cycle_data s
	INNER JOIN temp_data td ON td.system_id = s.system_id
	INNER JOIN duration_data dd ON dd.system_id = s.system_id
	ORDER BY s.system_name
;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_cycle_list(timestamptz, timestamptz) TO customer_role;
