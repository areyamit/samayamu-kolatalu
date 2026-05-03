CREATE OR REPLACE FUNCTION tsdata.get_pbu_stored_energy(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date)
 RETURNS TABLE(total_stored_energy numeric, average_soc numeric, minimum_soc numeric, maximum_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN  
    RETURN QUERY   
	    with soc_system_avg as (
 	        SELECT 
				ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS avg_soc, 
				ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS min_soc, 
				ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS max_soc
	        FROM tsdata.soc_data_hourly_pbu bdd
	        inner JOIN api.vw_string st ON st.string_id = bdd.string_id and st.current_version_ind = true and st.string_id = in_string_id
		),
		latest_power as (
			SELECT distinct on(sd.string_id) sd.string_id, sd.voltage_avg[in_pbu_position] as voltage_avg, sd.string_current_avg
			from tsdata.voltage_data_hourly_pbu sd
	        inner JOIN api.vw_string st ON st.string_id = sd.string_id and st.current_version_ind = true and  st.string_id = in_string_id
			order by sd.string_id, sd.bucket desc
		)

        select 
				round(sum(sp.voltage_avg * sp.string_current_avg),0) as total_stored_energy,
				round(avg(sa.avg_soc),0) as average_soc,
				round(min(sa.min_soc),0) as minimum_soc,
				round(max(sa.max_soc),0) as maximum_soc
 		from soc_system_avg sa
		cross join latest_power sp;
    END;
$function$

