CREATE OR REPLACE FUNCTION tsdata.get_system_charge_discharge_energy(in_system_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(global_discharge_energy bigint, global_charge_energy bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
 
    RETURN QUERY
		 
	with block_data_daily_discharging AS(     
	    select bd.block_id, sum(abs(bd.discharging_power)) as discharging_power
	    from tsdata.block_data_daily_discharging bd
	    join api.vw_block b ON b.block_id = bd.block_id
		join api.vw_inverter i on i.inverter_id = b.inverter_id and i.system_id = in_system_id
	    where bd.bucket BETWEEN in_start_date AND in_end_date
	    group by bd.block_id
	),
    block_data_daily_charging AS(    
    	select bd.block_id, sum(bd.charging_power) as charging_power
	    from tsdata.block_data_daily_charging bd
	    join api.vw_block b ON b.block_id = bd.block_id
		join api.vw_inverter i on i.inverter_id = b.inverter_id and i.system_id = in_system_id
	    where bd.bucket BETWEEN in_start_date AND in_end_date
	    group by bd.block_id
	)
    SELECT
	    sum(ABS(bddd.discharging_power))::bigint AS global_discharge_energy,
	    sum(bddc.charging_power)::bigint AS global_charge_energy
	FROM
        block_data_daily_charging bddc
    join
   		block_data_daily_discharging bddd on bddc.block_id = bddd.block_id;
    
--    JOIN
--    	api.vw_block b  ON b.block_id = bddd.block_id
--	JOIN
--    	api.vw_inverter i ON i.inverter_id = b.inverter_id and i.system_id = in_system_id;
 
END;       
 
$function$
