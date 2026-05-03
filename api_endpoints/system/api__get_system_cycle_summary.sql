DROP FUNCTION api.get_system_cycle_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_cycle_summary(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(system_id integer, system_name text, cycle_count bigint,
		total_charged_energy numeric, total_discharged_energy numeric, system_efficiency numeric,
		min_cycle_charged_energy numeric, min_cycle_discharged_energy numeric,
		max_cycle_charged_energy numeric, max_cycle_discharged_energy numeric,
		avg_cycle_charged_energy numeric, avg_cycle_discharged_energy numeric,
		min_cycle_efficiency numeric, max_cycle_efficiency numeric, avg_cycle_efficiency numeric,
		total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric,
		min_cycle_charged_plateau_energy numeric, min_cycle_discharged_plateau_energy numeric,
		max_cycle_charged_plateau_energy numeric, max_cycle_discharged_plateau_energy numeric,
		avg_cycle_charged_plateau_energy numeric, avg_cycle_discharged_plateau_energy numeric,
		min_cycle_plateau_energy_efficiency numeric, max_cycle_plateau_energy_efficiency numeric, avg_cycle_plateau_energy_efficiency numeric,
		min_cycle_string_count integer,max_cycle_string_count integer, avg_cycle_string_count numeric,
		avg_cycle_start_soc numeric, avg_cycle_end_soc numeric)

 LANGUAGE plpgsql
AS $function$
BEGIN
SET timescaledb.enable_tiered_reads = on;

RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	select s.system_id, s.system_name, count(*) as cycle_count,
		sum(c.energy_charged) as total_charged_energy,
		sum(c.energy_discharged) as total_discharged_energy,
		ROUND(100.0 * sum(c.energy_discharged)/sum(c.energy_charged), 2) as system_efficiency,
		min(c.energy_charged) as min_cycle_charged_energy,
		min(c.energy_discharged) as min_cycle_discharged_energy,
		max(c.energy_charged) as max_cycle_charged_energy,
		max(c.energy_discharged) as max_cycle_discharged_energy,
		avg(c.energy_charged) as avg_cycle_charged_energy,
		avg(c.energy_discharged) as avg_cycle_discharged_energy,
		ROUND(100.0 * min(c.efficiency), 2) as min_cycle_efficiency,
		ROUND(100.0 * max(c.efficiency), 2) as max_cycle_efficiency,
		ROUND(100.0 * avg(c.efficiency), 2) as avg_cycle_efficiency,
		sum(c.plateau_energy_charged) as total_charged_plateau_energy,
		sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
		min(c.plateau_energy_charged) as min_cycle_charged_plateau_energy,
		min(c.plateau_energy_discharged) as min_cycle_discharged_plateau_energy,
		max(c.plateau_energy_charged) as max_cycle_charged_plateau_energy,
		max(c.plateau_energy_discharged) as max_cycle_discharged_plateau_energy,
		avg(c.plateau_energy_charged) as avg_cycle_charged_plateau_energy,
		avg(c.plateau_energy_discharged) as avg_cycle_discharged_plateau_energy,
		ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_cycle_plateau_energy_efficiency,
		ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_cycle_plateau_energy_efficiency,
		ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_cycle_plateau_energy_efficiency,
		min(c.string_count) as min_cycle_string_count,
		max(c.string_count) as max_cycle_string_count,
		avg(c.string_count) as avg_cycle_string_count,
		avg(c.start_avg_soc) as avg_cycle_start_soc,
		avg(c.end_avg_soc) as avg_cycle_end_soc
	FROM tsdata.system_cycle c
	JOIN meta.vw_system s ON c.system_id =s.system_id
	WHERE s.system_id = in_system_id -- Filter by input system ID
		AND c.start_time >= in_start_date AND c.end_time <= in_end_date
	GROUP BY s.system_id, s.system_name
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_cycle_summary(int4, timestamptz, timestamptz) TO customer_role;
