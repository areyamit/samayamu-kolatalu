CREATE OR REPLACE FUNCTION tsdata.get_inverter_summary(in_start_date date, in_end_date date, in_inverter_id integer)
 RETURNS TABLE(block_charge_count bigint, block_discharge_count bigint, block_idle_count bigint, global_discharge_energy bigint, global_charge_energy bigint, average_soc numeric, minimum_soc numeric, maximum_soc numeric, avg_temp numeric, min_temp smallint, max_temp smallint, block_active_count bigint, block_offline_count bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN 
 
    RETURN QUERY
	
	-- section to get block counts	
	with block_latest as (
		select distinct on (bd.block_id) bd.block_id, bd.clock_time , bd.block_power
		from tsdata.block_data bd
	    JOIN
		    meta.blocks b  ON b.block_id = bd.block_id
		 where
		 b.inverter_id = in_inverter_id
		order by block_id, clock_time desc
	),
	final_block_charge_discharge_count as (
		select count(block_power) FILTER (WHERE block_power > 0) as block_charge_count,
		count(block_power) FILTER (WHERE block_power < 0) as block_discharge_count,
		count(block_power) FILTER (WHERE block_power = 0) as block_idle_count
		from block_latest
	),

	-- section to get block charging and discharging power
	block_data_daily_discharging AS(    
	    select block_id, sum(abs(discharging_power)) as discharging_power
	    from tsdata.block_data_daily_discharging
	    where bucket BETWEEN in_start_date AND in_end_date
	    group by block_id 
	),
    block_data_daily_charging AS(    
	    select block_id, sum(charging_power) as charging_power
	    from tsdata.block_data_daily_charging
	    where bucket BETWEEN in_start_date AND in_end_date
	    group by block_id 
	),
	final_charging_discharging as (
	    SELECT
		    sum(ABS(bddd.discharging_power))::bigint AS global_discharge_energy,
		    sum(bddc.charging_power)::bigint AS global_charge_energy
		FROM
	        block_data_daily_charging bddc
	    JOIN
	   		block_data_daily_discharging bddd
	    		on bddc.block_id = bddd.block_id
	    JOIN
	    	meta.blocks b  ON b.block_id = bddd.block_id
		WHERE b.inverter_id = in_inverter_id
	),
	-- section to get soc metrics
    soc_block_avg as (
        SELECT
            bd.block_id,
			avg(sd.soc_avg) as avg_soc,
			min(sd.soc_avg) as min_soc,
			max(sd.soc_avg) as max_soc

        FROM
            tsdata.soc_data_daily_avg sd
        inner JOIN meta.strings st ON st.string_id = sd.string_id and st.current_version_ind = true
        inner JOIN meta.cubes cu ON cu.cube_id  = st.cube_id  and cu.current_version_ind = TRUE
        inner JOIN meta.blocks bd ON bd.block_id = cu.block_id
		group by bd.block_id
	),
	final_soc_data as (
        select 
			avg(sa.avg_soc) as average_soc,
			min(sa.min_soc) as minimum_soc,
			max(sa.max_soc) as maximum_soc
		 from soc_block_avg sa
	),
	-- temperature data
	final_temp_data as (
        SELECT
			avg(td.temp_avg) as avg_temp,
			min(td.temp_min) as min_temp,
			max(td.temp_max) as max_temp
        FROM
            tsdata.temperature_data_daily td
        inner JOIN meta.strings st ON st.string_id = td.string_id and st.current_version_ind = true
        inner JOIN meta.cubes cu ON cu.cube_id  = st.cube_id  and cu.current_version_ind = TRUE
        inner JOIN meta.blocks bd ON bd.block_id = cu.block_id
	),	
	
	--active and offline block count
	last_block_data as (
		select block_id, max(clock_time) as last_row_date from block_data 
		group by block_id
	), 
	block_active_count as (
		select bd.block_id, bd.block_power from block_data bd join last_block_data lr on lr.block_id = bd.block_id and lr.last_row_date = bd.clock_time
	),
	final_block_active_count as ( 
		select 
			COUNT(case when block_power=0 then block_id end) as offline,
			COUNT(case when block_power!=0 then block_id end) as active
		from block_active_count
	)

	SELECT c.block_charge_count, c.block_discharge_count, c.block_idle_count, cd.global_discharge_energy, cd.global_charge_energy,
		soc.average_soc, soc.minimum_soc, soc.maximum_soc, td.avg_temp, td.min_temp, td.max_temp, 
		aic.active as block_active_count, aic.offline as block_offline_count
	FROM final_block_charge_discharge_count c
	CROSS JOIN final_charging_discharging cd
	CROSS JOIN final_soc_data soc
	CROSS JOIN final_temp_data td
	CROSS JOIN final_block_active_count aic;

END;       
 
$function$

