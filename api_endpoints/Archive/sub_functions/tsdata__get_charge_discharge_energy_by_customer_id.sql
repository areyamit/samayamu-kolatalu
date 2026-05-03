CREATE OR REPLACE FUNCTION tsdata.get_charge_discharge_energy_by_customer_id(in_customer_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(global_discharge_energy bigint, global_charge_energy bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
 
    RETURN QUERY
		
	with block_data_daily_discharging AS(     
	    select bd.block_id, sum(abs(bd.discharging_power)) as discharging_power
	    from tsdata.block_data_daily_discharging bd
	    join api.vw_block b ON b.block_id = bd.block_id
		join api.vw_inverter i on i.inverter_id = b.inverter_id 
		join api.vw_system s on s.system_id = i.system_id and s.customer_id = in_customer_id

	    where bd.bucket BETWEEN in_start_date AND in_end_date
	    group by bd.block_id
	),
    block_data_daily_charging AS(    
    	select bd.block_id, sum(bd.charging_power) as charging_power
    
	    from tsdata.block_data_daily_charging bd
	    join api.vw_block b ON b.block_id = bd.block_id
		join api.vw_inverter i on i.inverter_id = b.inverter_id 
		join api.vw_system s on s.system_id = i.system_id and s.customer_id = in_customer_id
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
--    
--    JOIN
--    	api.vw_block b  ON b.block_id = bddd.block_id
--	JOIN
--    	api.vw_inverter i ON i.inverter_id = b.inverter_id
--	JOIN
--    	api.vw_system sys ON i.system_id = sys.system_id
--		and sys.customer_id = in_customer_id;
 
END;       
 
$function$

