CREATE OR REPLACE FUNCTION tsdata.get_cube_charge_discharge_energy(in_cube_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(global_discharge_energy bigint, global_charge_energy bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
  
    RETURN QUERY 
	
		select sum(CASE WHEN bd.step_type_id = 3 THEN bd.power_sum ELSE 0 END)::bigint AS global_discharge_energy,
		sum(CASE WHEN bd.step_type_id = 2 THEN bd.power_sum ELSE 0 END)::bigint AS global_charge_energy
	    from tsdata.step_daily bd 
        inner JOIN api.vw_string st ON st.string_id = bd.string_id and st.current_version_ind = true and st.cube_id = in_cube_id
	    where bd.bucket BETWEEN in_start_date AND in_end_date;
 
END;       
 
$function$

