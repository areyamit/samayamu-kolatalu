-- DROP FUNCTION api.get_inverter_summary(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_inverter_summary(in_inverter_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(block_count bigint, block_charging_count bigint, block_discharging_count bigint, block_idle_count bigint, string_count bigint, string_active_count bigint, string_inactive_count bigint, inverter_power numeric, average_soc numeric, minimum_soc numeric, maximum_soc numeric, global_discharge_energy bigint, global_charge_energy bigint, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, fault_event_count bigint, warning_event_count bigint, event_count bigint, temp_avg numeric, temp_min numeric, temp_max numeric)
 LANGUAGE plpgsql
AS $function$
	declare tmp bigint = 3;

BEGIN
 	
		RETURN QUERY 
			with block_count as (
				select count(*) as block_count from api.vw_block where inverter_id = in_inverter_id
			),
			string_count as (
				select count(s.*) as string_count 
					from api.vw_string s 
					join api.vw_cube c on c.cube_id =  s.cube_id
					join api.vw_block b on b.block_id = c.block_id and b.inverter_id = in_inverter_id
			),
			latest_block_data as (
				select distinct on(bd.block_id) bd.block_id, bd.block_power from tsdata.block_data bd
				join api.vw_block bl on bl.block_id = bd.block_id and inverter_id = in_inverter_id
				order by bd.block_id, bd.clock_time desc
			),
			final_block_active_count as (
				select count(block_power) FILTER (WHERE block_power > 0) as block_charging_count,
				count(block_power) FILTER (WHERE block_power < 0) as block_discharging_count,
				count(block_power) FILTER (WHERE block_power = 0) as block_idle_count
				from latest_block_data
			),
			-- use the latest voltage_data for the string, when current != 0 then it is active
			string_latest as (
				select distinct on (v.string_id) v.string_id, v.clock_time , v.string_current
				from tsdata.voltage_data v
				join api.vw_string s on s.string_id = v.string_id
				join api.vw_cube c on c.cube_id = s.cube_id
			    join api.vw_block bl ON bl.block_id = c.block_id and bl.inverter_id = in_inverter_id
				order by v.string_id, v.clock_time desc
			),
			final_string_active_count as (
				select count(string_current) FILTER (WHERE string_current != 0) as string_active_count,
				count(string_current) FILTER (WHERE string_current = 0) as string_inactive_count
				from string_latest
			),
			-- placeholder of the event query until we have the data
			event_count as (
				SELECT e.string_id, CASE WHEN et.severity = 1 THEN 1 ELSE 0 END AS faults,
					CASE WHEN et.severity = 2 THEN 1 ELSE 0 END AS warning
				from tsdata.events e
				join meta.event_type et on et.event_type_id = e.event_type_id
				join api.vw_string s on s.string_id = e.string_id
				join api.vw_cube c on c.cube_id = s.cube_id
			    join api.vw_block bl ON bl.block_id = c.block_id and bl.inverter_id = in_inverter_id
			),
			final_event_count as (
				select sum(faults) as fault_count,
					sum(warning) as warning_count
				from event_count
			),
			temp_data as (
				select round(avg(td.temp_avg),1) as temp_avg, round(min(td.temp_min),1) as temp_min, round(max(td.temp_max),1) as temp_max
				from tsdata.temperature_data_daily td
				join api.vw_string s on s.string_id = td.string_id
				join api.vw_cube c on c.cube_id = s.cube_id
			    join api.vw_block bl ON bl.block_id = c.block_id and bl.inverter_id = in_inverter_id
			)

	        select b.block_count, bac.block_charging_count, bac.block_discharging_count, bac.block_idle_count, st.string_count, 
					sac.string_active_count, sac.string_inactive_count,
					e.total_stored_energy as inverter_power, e.average_soc, e.minimum_soc,  e.maximum_soc,
					cd.dis_energy, cd.chg_energy,
					ss.percent_less_than_4 as discharge_percentage_less_4, ss.percent_between_4_and_6 as discharge_percentage_between_4_6, 
					ss.percent_between_6_and_10 as discharge_percentage_between_6_10, ss.percent_greater_than_10 as discharge_percentage_greater_10, 
					ss.global_run_time as global_run_time_hours, ss.avg_discharge_duration as average_discharge_duration,
					COALESCE(ec.fault_count,0) as fault_event_count, COALESCE(ec.warning_count,0) as warning_event_count, COALESCE(ec.fault_count + ec.warning_count,0) as event_count,
					td.temp_avg, td.temp_min, td.temp_max
				 from block_count b 				
				cross join final_block_active_count bac
				cross join string_count st
				cross join final_string_active_count sac
				CROSS JOIN LATERAL ( SELECT ie.total_stored_energy, ie.average_soc, ie.minimum_soc, ie.maximum_soc  
						FROM tsdata.get_inverter_stored_energy(in_inverter_id, in_start_date, in_end_date) ie) e
				CROSS JOIN LATERAL ( SELECT icd.global_discharge_energy as dis_energy, icd.global_charge_energy as chg_energy 
										FROM tsdata.get_inverter_charge_discharge_energy(in_inverter_id, in_start_date, in_end_date) icd ) cd
				CROSS JOIN LATERAL (select percent_less_than_4, percent_between_4_and_6, percent_between_6_and_10, percent_greater_than_10, global_run_time, 
						avg_discharge_duration FROM  tsdata.get_inverter_step_summary(in_inverter_id, in_start_date, in_end_date)) ss
				CROSS JOIN final_event_count ec
				CROSS JOIN temp_data td;
	

 END;
$function$
;

