-- DROP FUNCTION api.get_string_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_string_summary(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_active_string bigint, count_inactive_string bigint, string_power numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_discharge_energy numeric, avg_charge_energy numeric, avg_run_time_hours bigint, avg_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_event bigint, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
 
BEGIN  
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;
 	
		RETURN QUERY 
			
			with string_list as (
			select * from meta.vw_string s where s.string_id = in_string_id
			),
			-- Get latest string measurements (last 24 hours before end_date)
			string_latest as (
				
				select  v.string_id,  v.string_current_avg,Round((v.string_power/1000),2) as string_power
				from tsdata.string_power_minute v
				join string_list s on s.string_id = v.string_id
				where v.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
				order by  v.bucket desc limit 1
			),
			-- Count active/inactive strings based on current readings
			final_string_active_count as (
				select count(string_current_avg) FILTER (WHERE string_current_avg != 0) as string_active_count,
				count(string_current_avg) FILTER (WHERE string_current_avg = 0) as string_inactive_count
				from string_latest
			),
			-- Count system events by severity (temporary implementation)
			event_count as (
				SELECT e.string_id, CASE WHEN et.severity = 1 THEN 1 ELSE 0 END AS faults,
					CASE WHEN et.severity = 2 THEN 1 ELSE 0 END AS warning
				from tsdata.event_data e
				join meta.event_types et on et.event_type_id = e.event_type_id
				join string_list s on s.string_id = e.string_id  
			),
			-- Count active/inactive strings based on current readings
			final_event_count as (
				select sum(faults) as fault_count,
					sum(warning) as warning_count
				from event_count
			),
			-- Get latest State of temperature data for each string
			temp_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max				 
				from string_list strlist
				join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
				order by tdh.string_id, tdh.bucket desc  
			),
			-- Aggregate SOC metrics 
			temp_data as(
				select Round(avg(temp_avg),2)  as temp_avg,Round(min(temp_min),2) as temp_min ,Round(max(temp_max),2) as temp_max
				from temp_latest
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max
						from string_list str
						join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
						where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
						order by tdh.string_id, tdh.bucket desc
			),
			-- Aggregate SOC metrics 
			soc_data as (
				select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as minimum_soc,Round(max(soc_max),2) as maximum_soc		   		
				from soc_latest
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
			step_data as (
			    select
			        COALESCE(sum(sc.energy_discharged),0)::numeric as dis_energy,
			        COALESCE(sum(sc.energy_charged),0)::numeric as chg_energy,
			        ROUND(avg(sc.total_discharge_duration),1)::numeric as avg_discharge_duration,
			        COALESCE(sum(sc.total_discharge_duration),0)::bigint as global_run_time
			    from tsdata.system_cycle sc
			    join string_list s
			        on s.system_id = sc.system_id
			    where sc.completed = TRUE
			      and sc.start_time between in_start_date and in_end_date
			)
			-- Final aggregated output combining all metrics
	        select 
					sac.string_active_count, sac.string_inactive_count,
					Round(vs.string_power,1) as block_power, e.average_soc, e.minimum_soc,  e.maximum_soc,
					round(cd.dis_energy,2), round(cd.chg_energy,2),
					cd.global_run_time as global_run_time_hours, cd.avg_discharge_duration as average_discharge_duration,
					COALESCE(ec.fault_count,0) as fault_event_count, COALESCE(ec.warning_count,0) as warning_event_count, COALESCE(ec.fault_count + ec.warning_count,0) as event_count,
					td.temp_avg, td.temp_min, td.temp_max
				from final_string_active_count sac, soc_data e,step_data cd,final_event_count ec, temp_data td,string_latest vs;

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_summary(int4, timestamptz, timestamptz) TO customer_role;