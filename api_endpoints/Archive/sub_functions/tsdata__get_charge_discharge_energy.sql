CREATE OR REPLACE FUNCTION tsdata.get_charge_discharge_energy(in_start_date date, in_end_date date)
 RETURNS TABLE(global_discharge_energy bigint, global_charge_energy bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
 
    RETURN QUERY
		
	with block_data_daily_discharging AS(
    
    select block_id, sum(abs(discharging_power)) as discharging_power
    
    from tsdata.block_data_daily_discharging
    where bucket BETWEEN in_start_date AND in_end_date
    group by block_id ) ,
    
       block_data_daily_charging AS(
    
    select block_id, sum(charging_power) as charging_power
    
    from tsdata.block_data_daily_charging
    where bucket BETWEEN in_start_date AND in_end_date
    group by block_id )
      
    
    SELECT
    sum(ABS(bddd.discharging_power))::bigint AS global_discharge_energy,
    sum(bddc.charging_power)::bigint AS global_charge_energy
	FROM
        block_data_daily_charging bddc
    
    join
   		block_data_daily_discharging bddd
    on bddc.block_id = bddd.block_id
    
    JOIN
    api.vw_block b  ON b.block_id = bddd.block_id;
--	JOIN
--    api.vw_inverter i ON i.inverter_id = b.inverter_id
--	JOIN
--    api.vw_system sys ON i.system_id = sys.system_id
--	join
--	api.vw_customer cust on sys.customer_id = cust.customer_id;
 
END;       
 
$function$

