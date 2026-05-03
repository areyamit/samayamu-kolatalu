-- GENERATED from release/V70.txt. Do not edit it manually.

-- >>> api_endpoints/system/api__get_system_cycle_list.sql
DROP FUNCTION api.get_system_cycle_list(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_cycle_list(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(cycle_id bigint, system_cycle_count integer, start_time timestamp with time zone, end_time timestamp with time zone, 
		charged_energy numeric, discharged_energy numeric, discharged_energy_per_pbu numeric, efficiency numeric,
		charged_plateau_energy numeric, discharged_plateau_energy numeric, plateau_energy_efficiency numeric,
		min_string_charged_energy numeric,
		max_string_charged_energy numeric,
		avg_string_charged_energy numeric,
		min_string_discharged_energy numeric,
		max_string_discharged_energy numeric,
		avg_string_discharged_energy numeric,
		string_count integer, completed bool)
 LANGUAGE plpgsql
AS $function$
BEGIN
SET timescaledb.enable_tiered_reads = on;

RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH cycle_string_data as (
		-- get the charge and discharge duration
		select sc.cycle_id, 
			min(sc.energy_charged) as min_string_charged_energy, 
			max(sc.energy_charged) as max_string_charged_energy, 
			avg(sc.energy_charged) as avg_string_charged_energy, 
			min(sc.energy_discharged) as min_string_discharged_energy, 
			max(sc.energy_discharged) as max_string_discharged_energy, 
			avg(sc.energy_discharged) as avg_string_discharged_energy
		FROM tsdata.string_cycle sc
		INNER JOIN tsdata.system_cycle c
			ON c.cycle_id = sc.cycle_id
		INNER JOIN meta.vw_system s ON c.system_id =s.system_id
		WHERE c.system_id = in_system_id -- Filter by input in_system_id
		GROUP BY sc.cycle_id
	)
	select c.cycle_id, c.system_cycle_count, c.start_time,c.end_time,
		c.energy_charged as charged_energy, c.energy_discharged as discharged_energy,
		CASE
			WHEN c.string_count = 0 THEN 0
			ELSE c.energy_discharged/(c.string_count * 28)
		END AS discharged_energy_per_pbu,
		ROUND(100.0 * c.efficiency, 2) as efficiency,
		c.plateau_energy_charged,
		c.plateau_energy_discharged,
		ROUND(100.0 *c.plateau_energy_efficiency, 2) as plateau_energy_efficiency,
		csd.min_string_charged_energy,
		csd.max_string_charged_energy,
		csd.avg_string_charged_energy,
		csd.min_string_discharged_energy,
		csd.max_string_discharged_energy,
		csd.avg_string_discharged_energy,
		c.string_count, c.completed
	FROM tsdata.system_cycle c
	INNER JOIN meta.vw_system s ON c.system_id =s.system_id
	INNER JOIN cycle_string_data csd ON csd.cycle_id = c.cycle_id
	WHERE s.system_id = in_system_id -- Filter by input system ID
		AND c.start_time >= in_start_date AND c.end_time <= in_end_date
	ORDER BY c.system_cycle_count
;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_cycle_list(int4, timestamptz, timestamptz) TO customer_role;
