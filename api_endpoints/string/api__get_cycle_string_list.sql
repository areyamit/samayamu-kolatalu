-- DROP FUNCTION api.get_cycle_string_list(int4);
CREATE OR REPLACE FUNCTION api.get_cycle_string_list(in_cycle_id integer)
 RETURNS TABLE(string_id int, charged_energy numeric, discharged_energy numeric,
        avg_charging_duration_hours numeric, avg_discharging_duration_hours numeric,
		 efficiency numeric,
		charged_plateau_energy numeric, discharged_plateau_energy numeric,plateau_energy_efficiency numeric,
		start_avg_soc numeric, end_avg_soc numeric
)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

RETURN QUERY
-- Get all strings cycle given cycle_id
	select s.string_id, s.energy_charged as charged_energy,s.energy_discharged as discharged_energy,
        s.avg_charging_duration_hours, s.avg_discharging_duration_hours,
		s.efficiency,
		s.plateau_energy_charged as charged_plateau_energy, s.plateau_energy_discharged as discharged_plateau_energy,s.plateau_energy_efficiency,
		s.start_avg_soc, s.end_avg_soc
	FROM tsdata.system_cycle c
    INNER JOIN tsdata.string_cycle s ON s.cycle_id = c.cycle_id
	JOIN meta.vw_system sy ON c.system_id =sy.system_id
	WHERE c.cycle_id = in_cycle_id -- Filter by input system ID
	order by s.string_id;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_cycle_string_list(int4) TO customer_role;
