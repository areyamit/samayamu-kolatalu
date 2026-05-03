CREATE OR REPLACE FUNCTION tsdata.get_string_stored_energy(in_string_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(total_stored_energy numeric, average_soc numeric, minimum_soc numeric, maximum_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
    RETURN QUERY   
	    with soc_system_avg as (
	        SELECT
				round(avg(sd.soc_avg),1) as avg_soc,
				round(min(sd.soc_avg),1) as min_soc,
				round(max(sd.soc_avg),1) as max_soc
 
	        FROM
	            tsdata.soc_data_hourly_avg sd
	        inner JOIN api.vw_string st ON st.string_id = sd.string_id and st.current_version_ind = true and st.string_id = in_string_id
		),
		latest_power as (
			select distinct on(sd.string_id) sd.string_id, sd.string_power 
			from tsdata.string_power_daily sd
	        inner JOIN api.vw_string st ON st.string_id = sd.string_id and st.current_version_ind = true and  st.string_id = in_string_id
			order by sd.string_id, sd.bucket desc
		),
		stored_power as (
			select sum(abs(string_power)) as stored_energy from latest_power
		)
        select 
				round(sum(sp.stored_energy),0) as total_stored_energy,
				round(avg(sa.avg_soc),0) as average_soc,
				round(min(sa.min_soc),0) as minimum_soc,
				round(max(sa.max_soc),0) as maximum_soc
 		from soc_system_avg sa
		cross join stored_power sp;
    END;
$function$

