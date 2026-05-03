CREATE OR REPLACE FUNCTION tsdata.get_customer_stored_energy_by_customer_id(in_customer_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(total_stored_energy numeric, average_soc numeric, minimum_soc numeric, maximum_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY 		
	    with user_system as  (
	        select s.system_id, s.nameplate_energy from api.vw_system s
	        inner JOIN api.vw_customer c ON c.customer_id = s.customer_id AND c.customer_id=in_customer_id	        
	    ),
	    soc_system_avg as (
	        SELECT
	            s.system_id, s.nameplate_energy * avg(sd.soc_avg) as stored_energy ,
				avg(sd.soc_avg) as avg_soc,
				min(sd.soc_avg) as min_soc,
				max(sd.soc_avg) as max_soc

	        FROM
	            tsdata.soc_data_daily_avg sd
	        inner JOIN api.vw_string st ON st.string_id = sd.string_id and st.current_version_ind = true
	        	
	        inner JOIN api.vw_cube cu ON cu.cube_id  = st.cube_id  and cu.current_version_ind = TRUE
	        inner JOIN api.vw_block bd ON bd.block_id = cu.block_id
	        inner JOIN api.vw_inverter i ON i.inverter_id = bd.inverter_id
	        inner join user_system s on s.system_id = i.system_id
			group by s.system_id, s.nameplate_energy
			)
		
        select 
				Round(sum(sa.stored_energy),2) as total_stored_energy,
				Round(avg(sa.avg_soc),1) as average_soc,
				Round(min(sa.min_soc),1) as minimum_soc,
				Round(max(sa.max_soc),1) as maximum_soc
 from soc_system_avg sa;
    END;
$function$

