CREATE OR REPLACE FUNCTION api.get_fleet_summary(in_start_date date, in_end_date date)
 RETURNS TABLE(count_customer bigint, count_system bigint, sum_nameplate numeric, global_discharge_energy numeric, global_charge_energy numeric, average_discharge_duration numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
		RETURN QUERY
		-- Count total number of systems
		with customer_count as (
				select count(*) as customer_count from meta.vw_customer
			),
			-- Count total number of systems
			system_count as (
				select count(*) as system_count from meta.vw_system
			),
			-- Get total nameplate energy for all systems
			nameplate_sum as (
				SELECT sum(s.nameplate_energy) AS total_nameplateenergy
   				FROM meta.vw_system s
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
			step_data as (
				select (sum(sd.energy_sum))/1000::numeric AS global_discharge_energy,
					   Round(AVG(sd.avg_duration),2)::numeric AS global_discharge_duration,
					   ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 4 AND avg_duration< 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 6 AND avg_duration<10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10
				from  meta.vw_string s
				join tsdata.step_daily sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
				where sd.step_type_id=3  and sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
			),
			step_data_chr as (
				select
		   			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
		   			SUM(ABS(avg_duration))::bigint  as total_duration
				from  meta.vw_string s
				join tsdata.step_daily sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
				where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_data as (

				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max,str.system_id
				from meta.strings str
				join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
 				JOIN meta.vw_system s ON str.system_id =s.system_id
				where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
			),
			str_energy as(
				select (avg(soc_avg)*s.nameplate_energy )/100 as stored_energy
				from soc_data sc
				JOIN meta.systems s ON sc.system_id =s.system_id
				group by sc.system_id,s.nameplate_energy
			),
			avg_storedenergy as(
			select round(sum(stored_energy),2) as total_stored_energy from str_energy
			),
			-- Aggregate SOC metrics across all strings
			agg_soc_data as (
				select Round(avg(soc_avg),2)  as avg_soc,Round(min(soc_min),2) as min_soc,Round(max(soc_max),2) as max_soc
					   --,Round(avg(stored_energy),2) as total_stored_energy
				from soc_data
			),
			/*-- Get latest State of Charge (SOH) data for each string
			soh_latest as(
					select  distinct on (soh.string_id) soh.string_id, soh.clock_time ,
					(CASE WHEN soh.string_soh = 0 THEN 100 ELSE 0 END) as soh_latest
						from  tsdata.step_soh_data soh
					JOIN meta.vw_string sl ON sl.string_id = soh.string_id
					where
						soh.clock_time between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
					order by soh.string_id, soh.clock_time desc
			),
			-- Aggregate SOH metrics across all strings
			soh_data as(
					select Round(avg(soh_latest),2)  as avg_soh,Round(min(soh_latest),2) as min_soh ,Round(max(soh_latest),2) as max_soh
					from soh_latest
			)*/

			soh_data as(
					select 0.0  as avg_soh, 0.0 as min_soh ,0.0 as max_soh

			)

			-- Final aggregated output combining all metrics
	        select cc.customer_count,sc.system_count, ns.total_nameplateenergy,Round(stp.global_discharge_energy,2),Round(stpc.global_charge_energy,2),
	        	   stp.global_discharge_duration,stp.percent_less_than_4,stp.percent_between_4_and_6,stp.percent_between_6_and_10,
	        	   stp.percent_greater_than_10,stpc.total_duration, seer.total_stored_energy,
				   asd.avg_soc,asd.min_soc,asd.max_soc,sohd.avg_soh,sohd.min_soh,sohd.max_soh
			from customer_count cc ,agg_soc_data asd,system_count sc,nameplate_sum ns ,step_data stp,soh_data sohd,avg_storedenergy seer, step_data_chr stpc;

 END;
$function$
;

-- Permissions

GRANT ALL ON FUNCTION api.get_fleet_summary(date, date) TO customer_role;



CREATE OR REPLACE FUNCTION api.get_fleet_list(in_start_date date, in_end_date date)
 RETURNS TABLE(customer_id integer, customer_name text, system_id integer, system_name text, sys_latitude double precision, sys_longitude double precision, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Base list of strings with their parent system and customer
with string_list as(
		select str.string_id,s.system_id,s.customer_id,s.system_name
		from meta.vw_string str
 		JOIN meta.vw_system s ON str.system_id =s.system_id
),
 -- Latest SOC (State of Charge) readings from previous 24 hours
soc_data as (
		select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,sl.system_id
		from string_list sl
		join tsdata.soc_data_minute_avg tdh   on sl.string_id=tdh.string_id
		where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by tdh.string_id, tdh.bucket desc
),
-- System-level SOC averages
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data	socd
		group by socd.system_id
),
-- Energy step data aggregated to kWh
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			(sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_discharge_energy,
			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration
		from  string_list stl
		join tsdata.step_daily sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Latest current readings for status determination
string_latest as (
		select distinct on (spmm.string_id) spmm.string_id, spmm.bucket,spmm.string_current_avg,strl.system_id
		from string_list strl
		join tsdata.string_power_minute spmm   on strl.string_id=spmm.string_id
		where spmm.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by spmm.string_id, spmm.bucket desc
),
-- System status based on current activity
system_status AS (
    	SELECT strl.system_id,
			CASE
            WHEN MIN(CASE WHEN string_current_avg = 0 THEN 1 ELSE 0 END) = 1 THEN 'Offline'  -- All strings have 0 current
            ELSE 'online'   -- At least one active string
        END AS status
    	FROM string_latest strl
    	GROUP BY strl.system_id
)
-- Final aggregation with customer context
select vc.customer_id,vc.customer_name,vs.system_id,vs.system_name,vs.location_lat,vs.location_long,round(std.global_charge_energy,2),round(std.global_discharge_energy,2),std.avg_duration ,soc.avg_soc, ss.status
from meta.vw_customer vc
join meta.vw_system vs on vs.customer_id=vc.customer_id
left join step_data std on std.system_id=vs.system_id
left join system_status ss on std.system_id=ss.system_id
left join agg_soc_data soc on std.system_id=soc.system_id;
END;
$function$
;

-- Permissions


GRANT ALL ON FUNCTION api.get_fleet_list(date, date) TO customer_role;



CREATE OR REPLACE FUNCTION api.get_system_summary(in_system_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(count_child bigint, child_group_name text, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_events bigint, count_string_charging bigint, count_string_discharging bigint)
 LANGUAGE plpgsql
AS $function$

BEGIN

RETURN QUERY
-- Count child groups-level 1 in the system
with group_count  AS (
     SELECT  COUNT(*)::bigint AS child_count,gt.group_name as child_group_name
	FROM meta.group_levels p
    join meta.group_types gt on p.group_type_id=gt.group_type_id
	join meta.vw_system vs on p.system_id = vs.system_id
	where p.level_num = 1 and p.system_id = in_system_id
    group by p.system_id ,gt.group_name

),
-- Get all strings belonging to the specified system
system_strings as (
	select  s.string_id,s.group_id,s.system_id
	from meta.vw_string s
	where s.system_id = in_system_id
),
-- Count total strings in the system
string_count as (
	select count(s.*) as string_count
	from system_strings s
),
-- Get total nameplate energy from the system
customer_nameplate_sum as (
	select sum(nameplate_energy) as total_nameplate_energy from meta.vw_system where system_id = in_system_id
),
-- Get latest string measurements (last 24 hours before end_date)
string_latest as (
	select distinct on (v.string_id) v.string_id, v.bucket , v.string_current_avg,v.string_power -- Get most recent record per string
	from tsdata.string_power_minute v
	join system_strings s on s.string_id = v.string_id
	where v.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by v.string_id, v.bucket desc
),
-- Count active/inactive strings based on current readings
final_string_active_count as (
	select count(string_current_avg) FILTER (WHERE string_current_avg != 0) as string_active_count,
	count(string_current_avg) FILTER (WHERE string_current_avg = 0) as string_inactive_count,
 		sum(CASE WHEN string_power > 0 THEN 1 ELSE 0 END)::bigint  AS count_string_discharging,
		sum(CASE WHEN string_power < 0 THEN 1 ELSE 0 END)::bigint  AS count_string_charging
	from string_latest
),
-- Count system events by severity (temporary implementation)
event_count as (
	SELECT e.string_id, CASE WHEN et.severity = 1 THEN 1 ELSE 0 END AS faults,
			CASE WHEN et.severity = 2 THEN 1 ELSE 0 END AS warning
	from tsdata.event_data e
	join meta.event_types et on et.event_type_id = e.event_type_id
	join system_strings s on s.string_id = e.string_id
),
-- Aggregate total faults and warnings
final_event_count as (
	select sum(faults) as fault_count,sum(warning) as warning_count
	from event_count
),
-- Calculate energy and duration metrics for charge/discharge cycles
step_data as (
	select (sum(sd.energy_sum))/1000::numeric AS global_discharge_energy,
		 Round(AVG(sd.avg_duration),2)::numeric AS global_discharge_duration,
		 ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 4 AND avg_duration< 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 6 AND avg_duration<10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10

	from  system_strings s
	join tsdata.step_daily sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	where sd.step_type_id=3  and sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
),
step_data_chr as (
	select
		 (sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
		 SUM(ABS(avg_duration))::bigint  as total_duration
	from  system_strings s
	join tsdata.step_daily sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
),
-- Get latest State of Charge (SOC) data for each string
soc_data as (
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
			tdh.soc_min,tdh.soc_max,((s.nameplate_energy*tdh.soc_avg )/100) as stored_energy
	from system_strings str
	join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
	JOIN meta.vw_system s ON str.system_id =s.system_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),
-- Aggregate SOC metrics across all strings
agg_soc_data as (
	select Round(avg(soc_avg),2)  as avg_soc,Round(min(soc_min),2) as min_soc,Round(max(soc_max),2) as max_soc,
		   Round(avg(stored_energy),2) as total_stored_energy
	from soc_data
)
-- Final aggregated output combining all metrics
 select gc.child_count,gc.child_group_name,strc.string_count, sac.string_active_count,  sac.string_inactive_count,
		ns.total_nameplate_energy, asd.total_stored_energy, asd.avg_soc,asd.min_soc,asd.max_soc ,
		round(stp.global_discharge_energy,2),round(stpc.global_charge_energy,2),
		stp.percent_less_than_4,stp.percent_between_4_and_6,stp.percent_between_6_and_10,
		stp.percent_greater_than_10,stpc.total_duration, stp.global_discharge_duration,fec.fault_count,
		fec.warning_count,	COALESCE(fec.fault_count + fec.warning_count,0) as event_count,sac.count_string_charging,
		sac.count_string_discharging
 from agg_soc_data asd,string_count strc,customer_nameplate_sum ns ,step_data stp,
		final_string_active_count sac,final_event_count fec, group_count gc, step_data_chr stpc;


 END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_summary(int4, date, date) TO customer_role;








CREATE OR REPLACE FUNCTION api.get_system_list(in_customer_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(customer_name text, system_id integer, system_name text, count_string bigint, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all strings belonging to the specified customer
with string_list as(
		select str.string_id,s.system_id,s.customer_id,s.system_name from meta.strings str
 		JOIN meta.vw_system s ON str.system_id =s.system_id
		WHERE s.customer_id = in_customer_id -- Filter by input customer ID
),
-- Get latest State of Charge (SOC) readings for each string
soc_data as (
		select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg, -- Get most recent record per string
					tdh.soc_min,tdh.soc_max ,sl.system_id
		from string_list sl
		join tsdata.soc_data_minute_avg tdh   on sl.string_id=tdh.string_id
		where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by tdh.string_id, tdh.bucket desc -- Latest record first
),
-- Count total strings per system
str_count as (
	select count(s.*)::bigint as string_count  , s.system_id
	from string_list s
	group by s.system_id -- Aggregate per system
),
-- Calculate average SOC per system
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data	socd
		group by socd.system_id -- Average across all strings in system
),
-- Aggregate energy metrics from daily step data
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			(sum(CASE WHEN sd.step_type_id=3 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_discharge_energy, -- Sum discharge energy
			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy, -- Sum charge energy
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration		-- Total duration across all steps
		from  string_list stl
		join tsdata.step_daily sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Get latest power readings for each string
string_latest as (
		SELECT distinct on (spm.string_id) spm.string_id, spm.string_current_avg,sls.system_id   -- Most recent reading per string
		FROM tsdata.string_power_minute spm
		JOIN string_list sls ON sls.string_id = spm.string_id
		where spm.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by spm.string_id, spm.bucket desc
),
-- Determine system status based on string activity
system_status AS (
    	SELECT  stl.system_id,
        CASE
            WHEN MIN(CASE WHEN stl.string_current_avg = 0 THEN 1 ELSE 0 END) = 1 THEN 'Offline' -- If all strings have 0 current, mark as Offline
            ELSE 'online' -- Any active string keeps system Active
        END AS status
    	FROM string_latest stl
    	GROUP BY stl.system_id
)
-- Final output combining all metrics
select vc.customer_name,vs.system_id,vs.system_name,strc.string_count ,Round(sd.global_charge_energy,2),Round(sd.global_discharge_energy,2),
		sd.avg_duration ,soc.avg_soc, ss.status
from meta.vw_customer vc
left join meta.vw_system vs on vs.customer_id=vc.customer_id and vc.customer_id=in_customer_id
left join str_count strc on vs.system_id=strc.system_id
left join step_data sd on sd.system_id=vs.system_id
left join system_status ss on sd.system_id=ss.system_id
left join agg_soc_data soc on sd.system_id=soc.system_id

where vc.customer_id= in_customer_id
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_list(int4, date, date) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_customer_summary(in_customer_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(count_system bigint, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$

BEGIN
RETURN QUERY
-- Count total system for given customer
with system_count as (
	select count(*) as system_count from meta.vw_system where customer_id=  in_customer_id
),
-- Get all strings belonging to the specified customer
customer_strings as (
	select distinct on(s.string_id) s.string_id,s.group_id,s.system_id
	from meta.strings s
	join meta.vw_system sy on sy.system_id = s.system_id  and sy.customer_id = in_customer_id
	order by s.string_id
),
-- Count total strings for given customer
string_count as (
	select count(s.*) as string_count
	from customer_strings s
),
-- Get total nameplate energy for given customer
customer_nameplate_sum as (
	select sum(nameplate_energy) as total_nameplate_energy from meta.vw_system where customer_id = in_customer_id
),
-- Get latest string measurements (last 24 hours before end_date)
string_latest as (
	select distinct on (v.string_id) v.string_id, v.bucket , v.string_current_avg
	from tsdata.string_power_minute v
	join customer_strings s on s.string_id = v.string_id
	where v.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by v.string_id, v.bucket desc
),
-- Count active/inactive strings based on current readings
final_string_active_count as (
	select count(string_current_avg) FILTER (WHERE string_current_avg != 0) as string_active_count,
	count(string_current_avg) FILTER (WHERE string_current_avg = 0) as string_inactive_count
	from string_latest
),
-- Calculate energy and duration metrics for charge/discharge cycles
step_data as (
	select (sum(sd.energy_sum))/1000::numeric AS global_discharge_energy,
		 Round(AVG(sd.avg_duration),2)::numeric AS global_discharge_duration,
		 ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 4 AND avg_duration< 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 6 AND avg_duration<10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10
	from  customer_strings s
	join tsdata.step_daily sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	where sd.step_type_id=3  and sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
),
step_data_chr as (
	select
		 (sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
		 SUM(ABS(avg_duration))::bigint  as total_duration
	from  customer_strings s
	join tsdata.step_daily sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
),
-- Get latest State of Charge (SOC) data for each string
soc_data as (
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
			tdh.soc_min,tdh.soc_max,str.system_id
	from customer_strings str
	join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
	JOIN meta.vw_system s ON str.system_id =s.system_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),

str_energy as(
	select (avg(soc_avg)*s.nameplate_energy )/100 as stored_energy
	from soc_data sc
	JOIN meta.systems s ON sc.system_id =s.system_id
	group by sc.system_id,s.nameplate_energy
			),
avg_storedenergy as(
	select round(sum(stored_energy),2) as total_stored_energy from str_energy
),
-- Aggregate SOC metrics across all strings
agg_soc_data as (
	select Round(avg(soc_avg),2)  as avg_soc,Round(min(soc_min),2) as min_soc,Round(max(soc_max),2) as max_soc
		   --,Round(avg(stored_energy),2) as total_stored_energy
	from soc_data
)
-- Final aggregated output combining all metrics
 select sc.system_count,strc.string_count, sac.string_active_count,  sac.string_inactive_count,
		ns.total_nameplate_energy, seer.total_stored_energy, asd.avg_soc,asd.min_soc,asd.max_soc ,
		Round(stp.global_discharge_energy,2),Round(stpc.global_charge_energy,2),
		stp.percent_less_than_4,stp.percent_between_4_and_6,stp.percent_between_6_and_10,
		stp.percent_greater_than_10,stpc.total_duration, stp.global_discharge_duration
 from agg_soc_data asd,system_count sc,string_count strc,customer_nameplate_sum ns ,step_data stp,final_string_active_count sac, avg_storedenergy seer, step_data_chr stpc;

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_summary(int4, date, date) TO customer_role;


  CREATE OR REPLACE FUNCTION api.get_group_meta_hierarchy(in_group_id integer, in_system_id integer)
 RETURNS TABLE(system_id integer, group_id integer, l1_group_name text, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN

-- Determine group hierarchy structure based on input parameters
If in_group_id!=0 then
	RETURN QUERY
	-- Case 1: When specific group ID is provided, get its direct children
	SELECT  ghc.system_id, ghc.group_id ,
	-- Use group type name or default to 'String' if null
	 COALESCE(gt.group_name,'String') as l1_group_name,
	-- Check if current level is the deepest in its system hierarchy
	case when sys.max_level_num  =ghc.level_num then true else false end as is_leaf
	FROM meta.group_levels ghc
	join meta.systems sys on sys.system_id=ghc.system_id
 	left join meta.group_levels gl on ghc.group_id = gl.parent_group_id   -- Find child groups
 	left JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id   -- Get child group
	group by  ghc.system_id, ghc.group_id , l1_group_name,is_leaf
	having ghc.group_id=in_group_id ;  -- Filter for specified group ID
Else
	-- Case 2: When group_id=0, get root-level groups for the system
	RETURN QUERY
	SELECT  ghc.system_id, ghc.parent_group_id ,  -- Will be NULL/0 for top-level groups
	-- Use current group's type name, default to 'String' if missing
	 COALESCE(gt.group_name,'String') as l1_group_name,
	-- Leaf check relative to system's max depth
	case when sys.max_level_num  =ghc.level_num then true else false end as is_leaf
	FROM meta.group_levels ghc
 	join meta.systems sys on sys.system_id=ghc.system_id   -- System constraints
  	JOIN meta.group_types gt ON ghc.group_type_id = gt.group_type_id  -- Current group's type
	group by  ghc.system_id, ghc.parent_group_id , l1_group_name,is_leaf -- Filter by specified system
	having ghc.system_id=in_system_id and ghc.parent_group_id =in_group_id ;   -- parent_group_id=0 for root groups
END If;
 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_meta_hierarchy(int4, int4) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_group_details(in_group_id integer, in_system_id integer)
 RETURNS TABLE(leaf_group_id integer, system_id integer, level_num integer, group_type_id integer, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Base CTE case: Start with the input group and determine if leaf node
with recursive all_group_children as (
	select g.group_id, g.system_id, g.parent_group_id, g.level_num,  g.group_type_id,
	-- Determine if current level is the deepest level in its system
	case when s.max_level_num=g.level_num then true else false end as is_leaf
	from meta.group_levels g
	join meta.systems s on s.system_id = g.system_id  -- Get system hierarchy metadata
	where g.group_id = in_group_id  -- Start from specified input group

	union
	-- Recursive case: Find all child groups in the hierarchy
	select g.group_id, g.system_id, g.parent_group_id, g.level_num, g.group_type_id ,
	case when s.max_level_num=g.level_num then true else false end as is_leaf
	from meta.group_levels g
	join all_group_children p on p.group_id = g.parent_group_id  -- Recursive join using parent ID
	join meta.systems s on s.system_id = g.system_id
)
-- Final selection of leaf nodes in the hierarchy
select agc.group_id,agc.system_id,agc.level_num,agc.group_type_id,agc.is_leaf
from all_group_children agc where agc.is_leaf=true;  -- Filter to only return deepest hierarchy nodes

 END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_details(int4, int4) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_group_hierarchy(in_group_id integer, in_system_id integer)
 RETURNS TABLE(leaf_group_id integer, system_id integer, group_id integer, l1_group_name text, l1_group_instance text, l1_group_id integer, l2_group_name text, l2_group_instance text, l2_group_id integer, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Recursive CTE to build a hierarchical tree from leaf nodes up to specified parent group
WITH RECURSIVE group_hierarchy AS (
	-- Base case: Start with leaf nodes (deepest level groups)
    SELECT
        gl.group_id AS leaf_group_id,gl.system_id,gl.parent_group_id as group_id,gl.group_type_id,  -- Immediate parent of leaf
        gt.group_name AS l1_group_name,gl.group_id AS l1_group_id,gl.group_instance_label AS l1_group_instance,   -- First level above leaf
        NULL::TEXT AS l2_group_name, NULL::INTEGER AS l2_group_id  ,NULL::TEXT AS l2_group_instance  ,  -- Initialize upper levels as null
		-- Flag true if current level is at max_depth-1 (direct parent of leaves)
		case when sys.max_level_num - 1= gl.level_num -1 then true else false end as is_leaf
    FROM meta.group_levels gl
    JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id
    join meta.systems sys on sys.system_id = gl.system_id
    WHERE gl.level_num = sys.max_level_num and gl.system_id=in_system_id -- Filter for specific system

    UNION ALL

    SELECT
        gh.leaf_group_id, gl.system_id, gl.parent_group_id as group_id,gl.group_type_id,  -- Preserve original leaf ID through recursion
        gt.group_name AS l1_group_name,gl.group_id AS l1_group_id,gl.group_instance_label AS l1_group_instance,  -- Current level becomes new L1
        gh.l1_group_name AS l2_group_name,gh.l1_group_id AS l2_group_id,gh.l1_group_instance AS l2_group_instance,   -- Previous L1 moves to L2
		-- Check if new level is at max_depth-1 for current system
		case when sys.max_level_num -1 =gl.level_num -1 then true else false end as is_leaf
    FROM meta.group_levels gl
    JOIN group_hierarchy gh ON gh.group_id = gl.group_id
    JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id
    join meta.systems sys on sys.system_id = gh.system_id
    WHERE gl.group_id <> in_group_id and gh.system_id=in_system_id  -- Stop recursion when reaching target group
)
-- Final selection of hierarchy chains ending at specified group
SELECT ghc.leaf_group_id, ghc.system_id, ghc.group_id , ghc.l1_group_name ,ghc.l1_group_instance, ghc.l1_group_id,
		ghc.l2_group_name,ghc.l2_group_instance, ghc.l2_group_id ,ghc.is_leaf
FROM group_hierarchy ghc
where ghc.group_id=in_group_id;  -- Filter for hierarchy paths ending at target group

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_hierarchy(int4, int4) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_summary(in_group_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(count_string bigint, count_child bigint, child_group_name text, avg_discharge_energy numeric, avg_charge_energy numeric, charge_power numeric, discharge_power numeric, rest_power numeric, sum_power numeric, avg_temp numeric, min_temp numeric, max_temp numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Recursive CTE to find all child groups in a hierarchy
with recursive all_group_children as (
	-- Base case: Start with the input group and check if it's a leaf node
	select g.group_id, g.system_id, g.parent_group_id, g.level_num,  g.group_type_id,
	-- Determine if current group is at deepest hierarchy level
	case when s.max_level_num=g.level_num then true else false end as is_leaf
	from meta.group_levels g
	join meta.systems s on s.system_id = g.system_id  -- Get system's max depth
	where g.group_id = in_group_id  -- Start from specified group
	union
	-- Recursive case: Find all child groups
	select g.group_id, g.system_id, g.parent_group_id, g.level_num, g.group_type_id ,
	case when s.max_level_num=g.level_num then true else false end as is_leaf
	from meta.group_levels g
	join all_group_children p on p.group_id = g.parent_group_id   -- Hierarchy traversal
	join meta.systems s on s.system_id = g.system_id
),
-- Get all strings belonging to groups in the hierarchy
string_list as(
	select * from all_group_children agc
	join meta.vw_string str on str.group_id = agc.group_id  -- Link groups to physical strings
),
-- Check if input group is a leaf node
leaf as(
	select agc.is_leaf from all_group_children agc
	where agc.group_id=in_group_id
),
-- Count total strings in the hierarchy
string_count as(
	select count(*) as string_count from string_list
),
-- Calculate child group count or string count based on leaf status
group_count AS (
     SELECT
        CASE
		-- If leaf node, use string count instead of child groups
            WHEN (SELECT lef.is_leaf FROM leaf lef) THEN (Select strc.string_count from string_count strc)  -- If it's a leaf, child count is 0
            ELSE COUNT(*)   -- Normal child group count
        END AS child_count,
        CASE
			-- Label as 'String' for leaf nodes
            WHEN (SELECT lef.is_leaf FROM leaf lef) THEN 'String'  -- No child groups for a leaf
            ELSE gt.group_name   -- Use actual group type name
        END AS child_group_name
    FROM all_group_children p
	LEFT join meta.group_levels gl on p.group_id=gl.parent_group_id  -- Find children
    left JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id  -- Get type names
    WHERE p.group_id = in_group_id
    GROUP BY p.group_id,gt.group_name
),
-- Calculate total energy metrics (kWh conversion)
tot_energy as(
	select (sum(CASE WHEN sd.step_type_id = 3 THEN sd.energy_sum ELSE 0 END)/1000)::numeric AS global_discharge_energy,
		   (sum(CASE WHEN sd.step_type_id = 2 THEN sd.energy_sum ELSE 0 END)/1000)::numeric AS global_charge_energy
	from string_list sl
	join tsdata.step_daily sd on sl.string_id=sd.string_id
	where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
),
-- Get latest power readings for each string
step_latest as(
	SELECT  distinct on (sh.string_id) sh.string_id, sh.bucket,sh.string_power  -- Get most recent record per string
    FROM tsdata.string_power_minute sh
    JOIN string_list sl ON sl.string_id = sh.string_id
    where sh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by sh.string_id, sh.bucket desc
),
-- Aggregate power metrics (kW conversion)
grp_pwr as (
	select
 		sum(CASE WHEN string_power > 0 THEN (string_power/1000) ELSE 0 END)::numeric AS discharge_power,
		sum(CASE WHEN string_power < 0 THEN (string_power/1000) ELSE 0 END)::numeric AS charge_power,
		sum(CASE WHEN string_power = 0 THEN (string_power/1000) ELSE 0 END)::numeric AS rest_power,
		Round(sum(string_power/1000),2) ::numeric as sum_power
	from step_latest
),
-- Get latest temperature readings
temp_latest as(
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max	-- Most recent temp per string
	from string_list strlist
	join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),
-- Calculate temperature statistics
temp_data as(
	select Round(avg(temp_avg),2)  as avg_temp,Round(min(temp_min),2) as min_temp ,Round(max(temp_max),2) as max_temp
	from temp_latest
),
-- Get latest State of Charge (SOC) readings
soc_latest as(
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max
	from  tsdata.soc_data_minute_avg tdh
	JOIN string_list sl ON sl.string_id = tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),
-- Calculate SOC statistics
soc_data as(
	select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as mini_soc ,Round(max(soc_max),2) as maxum_soc
	from soc_latest
),
/*
-- Get latest State of Health (SOH) readings
soh_latest as(
	select  distinct on (soh.string_id) soh.string_id, soh.clock_time ,
	(CASE WHEN soh.string_soh = 0 THEN 100 ELSE 0 END) as soh_latest
	from  tsdata.step_soh_data soh
	JOIN string_list sl ON sl.string_id = soh.string_id
	where
		soh.clock_time between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by soh.string_id, soh.clock_time desc
),
-- Calculate SOH statistics
soh_data as(
	select Round(avg(soh_latest),2)  as avg_soh,Round(min(soh_latest),2) as min_soh ,Round(max(soh_latest),2) as max_soh
	from soh_latest
)
*/

soh_data as(
	select 0.0  as avg_soh, 0.0 as min_soh ,0.0 as max_soh
)

-- Final aggregated output
select 	sc.string_count,gc.child_count,gc.child_group_name ,Round(te.global_charge_energy,2),Round(te.global_discharge_energy,2),
		Round(grpp.charge_power,2),Round(grpp.discharge_power,2),Round(grpp.rest_power,2),Round(grpp.sum_power,2),tmpd.avg_temp,tmpd.min_temp,
		tmpd.max_temp,socd.average_soc,socd.mini_soc,socd.maxum_soc,sohd.avg_soh,sohd.min_soh,sohd.max_soh,lf.is_leaf
from
		string_count sc ,group_count gc,tot_energy te,grp_pwr grpp,temp_data tmpd,soc_data socd,soh_data sohd,leaf lf;


 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_summary(int4, date, date) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_group_list(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(group_id integer, count_string bigint, parent_name text, parent_type text, sum_discharge_energy numeric, sum_charge_energy numeric, sum_power numeric, avg_temp numeric, avg_soc numeric, avg_soh numeric, status text, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY

with grp_hierarchy as(
	-- Get group hierarchy structure and associated string IDs
	select 	ggh.leaf_group_id, ggh.system_id, ggh.group_id , ggh.l1_group_name ,ggh.l1_group_instance,ggh.l2_group_instance,
			ggh.l1_group_id ,ggh.l2_group_name , ggh.l2_group_id ,str.string_id ,ggh.is_leaf
	from api.get_group_hierarchy(in_group_id ,in_system_id) ggh
	join meta.vw_string str on str.group_id=leaf_group_id
),

str_count as(
	-- Count number of strings per parent group
	select count(*) as string_count,l1_group_id from grp_hierarchy
	group by l1_group_id
),

grp_count as(
	-- Create formatted parent group names and types
	SELECT  --l2_group_name as child_group_name ,count(distinct(l2_group_id)) as child_count ,
			(rtrim(gh.l1_group_name,'s')||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as parent_name, gh.l1_group_name as parent_type,gh.l1_group_id,gh.is_leaf
	from grp_hierarchy  gh
	group by gh.l2_group_name,gh.l1_group_name,gh.l1_group_instance,gh.l1_group_id,gh.is_leaf
),

tot_energy as(
	-- Calculate total charge/discharge energy in kWh
	select (sum(CASE WHEN sd.step_type_id = 3 THEN sd.energy_sum ELSE 0 END)/1000)::numeric AS global_discharge_energy,
		   (sum(CASE WHEN sd.step_type_id = 2 THEN sd.energy_sum ELSE 0 END)/1000)::numeric AS global_charge_energy,l1_group_id
	from grp_hierarchy gh
	join tsdata.step_daily sd on gh.string_id=sd.string_id
	where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
	group by l1_group_id
),

step_latest as(
	-- Get latest power measurements for each string
	SELECT  distinct on (sh.string_id) sh.string_id, sh.bucket,sh.string_power,sh.string_current_avg,gh.l1_group_id
    FROM tsdata.string_power_minute sh
    JOIN grp_hierarchy gh ON gh.string_id = sh.string_id
    where sh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by sh.string_id, sh.bucket desc		-- Ensures latest reading per string
),

grp_pwr as (
	-- Aggregate power metrics per group
	select
 		--sum(CASE WHEN string_power > 0 THEN (string_power/1000) ELSE 0 END)::numeric AS sum_power,
		--sum(CASE WHEN string_power < 0 THEN (string_power/1000) ELSE 0 END)::bigint AS charge_power,
		--sum(CASE WHEN string_power = 0 THEN (string_power/1000) ELSE 0 END)::bigint AS rest_power,
		l1_group_id,Round(sum(ABS(string_power/1000)),2) ::numeric as sum_power
	from step_latest
	group by l1_group_id
),

temp_latest as(
	-- Get latest temperature readings
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max,ghh.l1_group_id
	from grp_hierarchy ghh
	join tsdata.temperature_data_minute tdh   on ghh.string_id=tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),

temp_data as(
	-- Calculate temperature statistics
	select Round(avg(temp_avg),2)  as avg_temp,Round(min(temp_min),2) as min_temp ,Round(max(temp_max),2) as max_temp,l1_group_id
	from temp_latest
	group by l1_group_id
),

soc_latest as(
	 -- Get latest state-of-charge readings
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max,ghh.l1_group_id
	from  tsdata.soc_data_minute_avg tdh
	JOIN grp_hierarchy ghh ON ghh.string_id = tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),

soc_data as(
	-- Calculate SOC statistics
	select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as mini_soc ,Round(max(soc_max),2) as maxum_soc,l1_group_id
	from soc_latest
	group by l1_group_id
),

/*soh_latest as(
	-- Get latest state-of-health measurements
		select  distinct on (soh.string_id) soh.string_id, soh.clock_time ,
		(CASE WHEN soh.string_soh = 0 THEN 100 ELSE 0 END) as soh_latest  ,sl.l1_group_id
	from  tsdata.step_soh_data soh
	JOIN grp_hierarchy sl ON sl.string_id = soh.string_id
	where
		soh.clock_time between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by soh.string_id, soh.clock_time desc
),

soh_data as(
	-- Calculate SOH statistics
	select Round(avg(soh_latest),2)  as avg_soh,Round(min(soh_latest),2) as min_soh ,Round(max(soh_latest),2) as max_soh,l1_group_id
	from soh_latest
	group by l1_group_id
),*/

group_status AS (
		-- Determine group online/offline status
    	SELECT l1_group_id,
			CASE
            WHEN MIN(CASE WHEN string_current_avg = 0 THEN 1 ELSE 0 END) = 1 THEN 'Offline'
            ELSE 'online'
        END AS status
    	FROM step_latest
    	GROUP BY l1_group_id
)
-- Final aggregated dataset
select 	sc.l1_group_id,sc.string_count,gc.parent_name,gc.parent_type,Round(te.global_charge_energy,2),Round(te.global_discharge_energy,2),
		Round(grpp.sum_power,2),tmpd.avg_temp,socd.average_soc,0.0 as avg_soh,gs.status,gc.is_leaf
from 	str_count sc
left join 	grp_count gc on sc.l1_group_id=gc.l1_group_id
left join 	tot_energy te on sc.l1_group_id=te.l1_group_id
left join 	grp_pwr grpp on sc.l1_group_id=grpp.l1_group_id
left join 	temp_data tmpd on sc.l1_group_id=tmpd.l1_group_id
left join	soc_data socd on sc.l1_group_id=socd.l1_group_id
--left join	soh_data sohd on sc.l1_group_id=sohd.l1_group_id
left join 	group_status gs on sc.l1_group_id=gs.l1_group_id;
 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_list(int4, int4, date, date) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_list(in_group_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(string_name text, string_id integer, avg_soc numeric, sum_voltage numeric, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
   -- Base list of strings belonging to the specified group
	with string_list as(
	select vs.string_id,vs.string_num,gl.group_id,gl.system_id
	from meta.vw_string vs
	join meta.group_levels gl on vs.group_id=gl.group_id and gl.group_id=in_group_id

	),
-- Latest temperature readings (last 24h) for each string
temp_latest as(
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg	,	strlist.string_num
	from string_list strlist
	join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),
-- Average temperatures per string
temp_data as(
	select Round(avg(tmp.temp_avg),2)  as avg_temp,tmp.string_id,tmp.string_num
	from temp_latest tmp
	group by tmp.string_id,tmp.string_num  -- Individual string aggregates
),
 -- Latest voltage readings (last 24h) for each string
 vol_latest AS (
        SELECT   distinct on (sp.string_id) sp.string_id, sp.bucket ,sp.string_voltage_sum
        FROM  string_list sl
        LEFT JOIN tsdata.string_power_minute  sp ON sl.string_id = sp.string_id
        where sp.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
		order by sp.string_id, sp.bucket desc
    ),
  -- Latest state-of-charge readings (last 24h)
   soc_latest as(
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max
	from  tsdata.soc_data_minute_avg tdh
	JOIN string_list sl ON sl.string_id = tdh.string_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	order by tdh.string_id, tdh.bucket desc
),
-- Average SOC per string
soc_data as(
	select Round(avg(socl.soc_avg),2)  as average_soc,socl.string_id
	from soc_latest socl
	group by socl.string_id
)
-- Final formatted output
    SELECT
       ('String '|| LPAD(vs.string_num::TEXT, 2, '0')) as string_name,
		vs.string_id,
        s.average_soc,
		Round(v.string_voltage_sum,2) as voltage_sum,
        Round(t.avg_temp,1) as avg_temp
    from string_list vs
	left join temp_data t on t.string_id=vs.string_id
	left join vol_latest v on t.string_id=v.string_id
	left join soc_data s on s.string_id=v.string_id;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_list(int4, date, date) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_string_summary(in_string_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(count_active_string bigint, count_inactive_string bigint, string_power numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_discharge_energy numeric, avg_charge_energy numeric, avg_run_time_hours bigint, avg_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_event bigint, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$

BEGIN

		RETURN QUERY

			with string_list as (
			select * from meta.vw_string s where s.string_id = in_string_id
			),
			-- Get latest string measurements (last 24 hours before end_date)
			string_latest as (

				select  v.string_id,  v.string_current_avg,Round((v.string_power/1000),2) as string_power
				from tsdata.string_power_minute v
				join string_list s on s.string_id = v.string_id
				where v.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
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
				where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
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
						where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
						order by tdh.string_id, tdh.bucket desc
			),
			-- Aggregate SOC metrics
			soc_data as (
				select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as minimum_soc,Round(max(soc_max),2) as maximum_soc
				from soc_latest
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
			step_data as (
				select (sum(CASE WHEN sd.step_type_id  = 3  THEN sd.energy_sum ELSE 0 END))/1000::numeric AS dis_energy,
		   			(sum(CASE WHEN sd.step_type_id  = 2  THEN sd.energy_sum ELSE 0 END))/1000::numeric AS chg_energy,
		   			Round(avg(CASE WHEN sd.step_type_id  = 3  THEN sd.avg_duration ELSE 0 END),1)::numeric AS avg_discharge_duration,
		   			SUM(ABS(avg_duration))::bigint  as global_run_time
				from  string_list s
				join tsdata.step_daily sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
				where sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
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


GRANT ALL ON FUNCTION api.get_string_summary(int4, date, date) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_pbu_list(in_string_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(string_id integer, pbu_pos integer, pbu_name text, avg_soc numeric, sum_voltage numeric, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
-- Define a Common Table Expression (CTE) to generate PBU names and positions for each string
with strings_with_pbu as (
    SELECT
        vs.string_id,
        gs.series AS soc_index,    -- Index to reference SOC/voltage/temperature array positions
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbu_name,   -- Generate PBU name (e.g., PBU01, PBU02)
		gs.series AS pbu_position  -- Numerical position of the PBU
    FROM
        meta.vw_string vs,
        generate_series(1, 28) AS gs(series)  -- Generate 28 PBUs per string
        WHERE vs.string_id=in_string_id    -- Input parameter: specific string ID
),
-- CTE to get latest State of Charge (SOC) values for each PBU in the last 24 hours
pbu_daily_soc as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.soc_avg[sp.soc_index] as soc_value,  -- Get SOC value using array index
    bucket
FROM
    strings_with_pbu sp
    left join tsdata.soc_data_minute_pbu dp
    ON sp.string_id = dp.string_id
    AND bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' ) -- 24-hour window
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC  -- Get most recent record
),
-- CTE to get latest voltage values for each PBU in the last 24 hours
pbu_daily_vol as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.voltage_avg[sp.soc_index] as voltage_sum, -- Get voltage value using array index
    bucket
FROM
    strings_with_pbu sp
    left join tsdata.voltage_data_minute_pbu dp
    ON sp.string_id = dp.string_id
    AND bucket BETWEEN (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC
),
-- CTE to get latest temperature values for each PBU in the last 24 hours
pbu_daily_tmp as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
     sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.temp_avg[sp.soc_index] as temp_avg_value,  -- Get temperature value using array index
    bucket
FROM strings_with_pbu sp
    left join
    tsdata.temperature_data_minute_pbu dp
   ON sp.string_id = dp.string_id
   AND bucket BETWEEN (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC
),
-- Combine all metrics into a single dataset
pbu_list as(
SELECT

    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
   pd.soc_value as soc_avg_value,
    v.voltage_sum as voltage_sum_value,
    pt.temp_avg_value as temp_avg_value
FROM
    strings_with_pbu sp
    LEFT JOIN
    pbu_daily_soc pd
    ON sp.string_id = pd.string_id
    AND sp.pbu_name = pd.pbu_name
     LEFT join pbu_daily_vol v on pd.string_id = v.string_id
     and  pd.pbu_name= v.pbu_name
     and pd.bucket=v.bucket
    LEFT join pbu_daily_tmp pt on pd.string_id = pt.string_id
    and  pd.pbu_name= pt.pbu_name
    and pd.bucket=pt.bucket
    )
-- Final aggregated output
SELECT pl.string_id,pl.pbu_position,pl.pbu_name,
 ROUND(avg(pl.soc_avg_value),1) as soc_avg,
    Round(avg(pl.voltage_sum_value),1) as sum_voltage,
    ROUND(avg(pl.temp_avg_value),1) as temp_avgerage
	from  pbu_list pl

group by pl.string_id,pl.pbu_position,pl.pbu_name
order by pl.string_id,pl.pbu_position,pl.pbu_name;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_list(int4, date, date) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_pbu_summary(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date)
 RETURNS TABLE(pbu_power numeric, count_active_pbu bigint, count_offline_pbu bigint, avg_soc numeric, min_soc numeric, max_soc numeric, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$

BEGIN

		RETURN QUERY
			-- Get latest voltage and calculated power for a specific PBU position
			with pbu_latest as (
				select v.voltage_avg[in_pbu_position] as pbu_voltage,  (v.voltage_avg[in_pbu_position]*string_current_avg)/1000 as pbu_power   -- Access specific PBU position in voltage array
				from tsdata.voltage_data_minute_pbu v
				join meta.vw_string s on s.string_id = v.string_id and s.string_id = in_string_id   -- Filter by input string ID
				order by v.bucket desc limit 1 -- Get only the most recent record
			),
			-- Count active/inactive PBUs based on voltage readings
			final_pbu_active_count as (
				select count(pbu_voltage) FILTER (WHERE pbu_voltage != 0) as pbu_active_count,
					count(pbu_voltage) FILTER (WHERE pbu_voltage = 0) as pbu_inactive_count
				from pbu_latest
			),
			-- Get latest temperature readings for specific PBU position
			temp_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg[in_pbu_position] ,tdh.temp_min[in_pbu_position],tdh.temp_max[in_pbu_position]	-- Temperature array access
				from meta.vw_string s
				join tsdata.temperature_data_minute_pbu tdh   on s.string_id=tdh.string_id and s.string_id = in_string_id  -- Filter by input string ID
				where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )  -- 24-hour window
				order by tdh.string_id, tdh.bucket desc  -- Get latest record per string
			),
			-- Aggregate temperature statistics
			temp_data as (
				select round(avg(td.temp_avg),1) as temp_avg, round(min(td.temp_min),1) as temp_min, round(max(td.temp_max),1) as temp_max
				from temp_latest td
			),
			-- Get latest State of Charge (SOC) readings for specific PBU position
			soc_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg[in_pbu_position],-- SOC array access
						tdh.soc_min[in_pbu_position],tdh.soc_max[in_pbu_position]
						from meta.vw_string  str
						join tsdata.soc_data_minute_pbu tdh   on str.string_id=tdh.string_id
						JOIN meta.vw_system s ON str.system_id =s.system_id and str.string_id = in_string_id  -- Filter by input string ID
						where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND (in_end_date + INTERVAL '1 days' )
						order by tdh.string_id, tdh.bucket desc -- Get latest record per string
			),
			-- Aggregate SOC statistics
			soc_data as (
				select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as minimum_soc,Round(max(soc_max),2) as maximum_soc

				from soc_latest
			)
			-- Final combined output with cross-joined statistics
	        select
					vl.pbu_power, sac.pbu_active_count, sac.pbu_inactive_count,
					e.average_soc, e.minimum_soc,  e.maximum_soc,
					td.temp_avg, td.temp_min, td.temp_max
				from final_pbu_active_count sac,soc_data e,pbu_latest vl
				CROSS JOIN temp_data td;

 END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_summary(int4, int4, date, date) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_breadcrumbs(in_level character varying, in_id integer, in_pos integer DEFAULT 0)
 RETURNS SETOF json
 LANGUAGE plpgsql
AS $function$
BEGIN
	-- Check if the requested level is 'customer'
    IF in_level = 'customer' THEN
	-- Customer level: Returns basic customer information as JSON
        RETURN QUERY
        SELECT json_build_object(
            'id', c.customer_id,
            'name', c.customer_name
        )
        FROM meta.vw_customer c
        WHERE c.customer_id = in_id;  -- Filter by provided customer ID
    END IF;

	-- Check if the requested level is 'system'
    IF in_level = 'system' THEN
	-- System level: Returns customer info with nested system information
        RETURN QUERY
        SELECT json_build_object(
            'id', c.customer_id,
            'name', c.customer_name,
            'systems', json_build_object(  -- Nested system object
                'id', s.system_id,
                'name', s.system_name
            )
        )
        FROM meta.vw_system s
        JOIN meta.vw_customer c ON c.customer_id = s.customer_id
        WHERE s.system_id = in_id;  -- Filter by provided system ID
    END IF;

	-- Check if the requested level is 'group'
    IF in_level = 'group' THEN
	-- Group level: Returns hierarchical group structure using recursive CTE
        RETURN QUERY
        WITH RECURSIVE hierarchy AS (
			-- Anchor member: Get starting group (base case of recursion)
            SELECT
                g.group_id,
                g.system_id,
                g.parent_group_id,
                g.group_instance_label AS name,
                gt.group_type_id,
                gt.group_name,
                g.level_num
            FROM meta.group_levels g
            JOIN meta.systems s ON g.system_id = s.system_id
            JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
            WHERE g.group_id = in_id  -- Start from specified group ID

            UNION ALL
			-- Recursive member: Traverse up the hierarchy through parent groups
            SELECT
                g.group_id,
                g.system_id,
                g.parent_group_id,
                g.group_instance_label AS name,
                gt.group_type_id,
                gt.group_name,
                g.level_num
            FROM meta.group_levels g
            JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
            JOIN hierarchy h ON g.group_id = h.parent_group_id  -- Recursive join
        )
		-- Build nested JSON structure with aggregated groups
        SELECT json_build_object(
            'id', c.customer_id,
            'name', c.customer_name,
            'systems', json_build_object(
                'id', s.system_id,
                'name', s.system_name,
                'groups', json_agg(   -- Aggregate all groups into JSON array
                    json_build_object(
                        'id', h.group_id,
                        'name', h.name,
                        'type', h.group_name,
                        'is_leaf', CASE WHEN s.max_level_num = h.level_num THEN TRUE ELSE FALSE END
                    ) ORDER BY h.level_num   -- Maintain hierarchy order
                )
            )
        )
        FROM hierarchy h
        JOIN meta.systems s ON s.system_id = h.system_id
        JOIN meta.customers c ON c.customer_id = s.customer_id
        GROUP BY c.customer_id, c.customer_name, s.system_id, s.system_name;
    END IF;

	-- Check if the requested level is 'string'
    IF in_level = 'string' THEN
	 -- String level: Returns group hierarchy with string information
        RETURN QUERY
        WITH RECURSIVE hierarchy AS (
				-- Start from string level and traverse group hierarchy upwards
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    gt.group_name,
                    g.level_num
                FROM meta.strings st
                JOIN meta.group_levels g ON st.group_id = g.group_id
                JOIN meta.systems s ON g.system_id = s.system_id
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                WHERE st.string_id = in_id  -- Filtering on given string_id

                UNION ALL
				-- Recursive parent group traversal (same as group level)
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    gt.group_name,
                    g.level_num
                FROM meta.group_levels g
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                JOIN hierarchy h ON g.group_id = h.parent_group_id
            )
		-- Build JSON with string details in leaf nodes
        SELECT json_build_object(
                'id', c.customer_id,
                'name', c.customer_name,
                'systems', json_build_object(
                    'id', s.system_id,
                    'name', s.system_name,
                    'groups', json_agg(
						-- Add string information to leaf nodes
                        CASE
                            WHEN s.max_level_num = h.level_num THEN
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', true,
									-- Subquery for associated strings
                                    'strings', (SELECT json_agg(json_build_object('id', st.string_id, 'num', st.string_num))
                                                FROM meta.strings st
                                                WHERE st.group_id = h.group_id AND st.string_id = in_id)
                                )
                            ELSE
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', false
                                )
                        END ORDER BY h.level_num
                    )
                )
            )
        FROM hierarchy h
        JOIN meta.systems s ON s.system_id = h.system_id
        JOIN meta.customers c ON c.customer_id = s.customer_id
        GROUP BY c.customer_id, c.customer_name, s.system_id, s.system_name;
    END IF;

	-- Check if the requested level is 'pbu'
    IF in_level = 'pbu' THEN
		-- PBU level: Similar to string level but adds PBU position information
        RETURN QUERY
        WITH RECURSIVE hierarchy AS (
		-- Same hierarchy traversal as string level
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    gt.group_name,
                    g.level_num
                FROM meta.strings st
                JOIN meta.group_levels g ON st.group_id = g.group_id
                JOIN meta.systems s ON g.system_id = s.system_id
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                WHERE st.string_id = in_id  -- Filtering on given string_id

                UNION ALL
				-- Recursive parent group traversal
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    gt.group_name,
                    g.level_num
                FROM meta.group_levels g
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                JOIN hierarchy h ON g.group_id = h.parent_group_id
            )
		-- Build JSON with PBU position information in leaf nodes
        SELECT json_build_object(
                'id', c.customer_id,
                'name', c.customer_name,
                'systems', json_build_object(
                    'id', s.system_id,
                    'name', s.system_name,
                    'groups', json_agg(
                        CASE
                            WHEN s.max_level_num = h.level_num THEN
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', true,
                                    'strings', (SELECT json_agg(json_build_object('id', st.string_id, 'num', st.string_num))
                                                FROM meta.strings st
                                                WHERE st.group_id = h.group_id AND st.string_id = in_id),
                                    'pbus', json_build_object('num', in_pos)
                                )
                            ELSE
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', false
                                )
                        END ORDER BY h.level_num
                    )
                )
            )
        FROM hierarchy h
        JOIN meta.systems s ON s.system_id = h.system_id
        JOIN meta.customers c ON c.customer_id = s.customer_id
        GROUP BY c.customer_id, c.customer_name, s.system_id, s.system_name;
    END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_breadcrumbs(varchar, int4, int4) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_detailed_discharge_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT sd.bucket,sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range
			AND  sys.customer_id = in_customer_id

        GROUP BY sd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY sd.bucket,sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
	SELECT sd.bucket,sys.system_id,sys.system_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM  meta.vw_string s
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id -- Get daily step discharge data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range
			AND  sys.customer_id = in_customer_id

        GROUP BY sd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY sd.bucket,sys.system_id,sys.system_name;
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_discharge_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_detailed_duration_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             sd.bucket,sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY sd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY sd.bucket,sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
            SELECT
             sd.bucket,sys.system_id,sys.system_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range
			AND sys.customer_id = in_customer_id
         GROUP BY sd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY sd.bucket,sys.system_id,sys.system_name;
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_duration_trend(int4, date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_customer_detailed_soc_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY
        SELECT bdd.bucket,sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd   -- Get hourly soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id   -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )   -- Filter by date range

        GROUP BY bdd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY bdd.bucket,sys.system_id,sys.system_name;
	END IF;

	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	IF in_time_bucket != 'hourly' then
    	RETURN QUERY
	        SELECT bdd.bucket,sys.system_id,sys.system_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd   -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id    -- Join to system view and filter on desired customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	       GROUP BY bdd.bucket,sys.system_id,sys.system_name   -- Group by time window and system attributes
		   ORDER BY bdd.bucket,sys.system_id,sys.system_name;
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_soc_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_detailed_temperature_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems of a customer
		RETURN QUERY
        SELECT bdd.bucket,sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY bdd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY bdd.bucket,sys.system_id,sys.system_name;
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems of a customer
	ELSE
    	RETURN QUERY
	         SELECT bdd.bucket,sys.system_id,sys.system_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY bdd.bucket,sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY bdd.bucket,sys.system_id,sys.system_name;
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_detailed_temperature_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_discharge_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
        SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step  data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to customer view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE
			sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
			AND  sys.customer_id = in_customer_id
        GROUP BY sd.bucket; -- Group results by time bucket
ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
	SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
       	FROM  meta.vw_string s
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
		JOIN meta.vw_system sys ON s.system_id = sys.system_id   --Join to system view and filter on desired customer id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE
			sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
			AND  sys.customer_id = in_customer_id
        GROUP BY sd.bucket;  -- Group results by time bucket
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_discharge_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_duration_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge duration data
		RETURN QUERY
        SELECT
             sd.bucket, AVG(avg_duration) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        --JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  --Join to customer view and filter on desired customer id
        WHERE sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by discharge step type
				AND cust.customer_id= in_customer_id
         GROUP BY sd.bucket  ; -- Group results by time bucket

ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
 	RETURN QUERY
        SELECT
             sd.bucket, Round(AVG(avg_duration),2) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd   -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id -- Join to system view on system id
        --JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id   --Join to customer view and filter on desired customer id
        WHERE sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by discharge step type
				AND cust.customer_id = in_customer_id
         GROUP BY sd.bucket  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_duration_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_soc_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
		RETURN QUERY
        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd -- Get daily SOC data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
		JOIN meta.vw_system sys ON st.system_id = sys.system_id   -- Join system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

        GROUP BY bdd.bucket;  -- Group results by time bucket
	ELSE
	    RETURN QUERY
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
			JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join system view  on system id
	        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id   -- Join customer view  on customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket;  -- Group results by time bucket
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_soc_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_customer_temperature_trend(in_customer_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
		RETURN QUERY
        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id -- Join to customer view and filter on desired customer id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

        GROUP BY bdd.bucket;  -- Group results by time bucket

	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
    	RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id  -- Join to system view on system id
	        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id AND cust.customer_id = in_customer_id  -- Join to customer view and filter on desired customer id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket;  -- Group results by time bucket
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_customer_temperature_trend(int4, date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_fleet_charge_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type is charge
        SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=2  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM  meta.vw_string s
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id  -- Get hourly step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE
			sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )     -- Filter by date range
        GROUP BY sd.bucket;  -- Group results by time bucket
ELSE
		-- Default case: return aggregated daily step charge energy data
    	-- (Triggers for any value other than 'hourly')
 	RETURN QUERY
	--Calculate sum of charge energy when the  step type is charge
	SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=2  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM  meta.vw_string s
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE
			sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )          -- Filter by date range
        GROUP BY sd.bucket;  -- Group results by time bucket
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_charge_trend(date, date, varchar) TO customer_role;



CREATE OR REPLACE FUNCTION api.get_fleet_detailed_charge_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step charge data for the all systems
 		RETURN QUERY
        SELECT sd.bucket,cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
		FROM  meta.vw_string s
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step charge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id -- Join to customer view and get customer data
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )     -- Filter by date range
        GROUP BY sd.bucket,cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		ORDER BY sd.bucket,cust.customer_id,cust.customer_name;
ELSE
 	RETURN QUERY
	SELECT sd.bucket,cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
		FROM  meta.vw_string s
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step charge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id  -- Join to system view
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id  -- Join to customer view and get customer data
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )        -- Filter by date range
        GROUP BY sd.bucket,cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		ORDER BY sd.bucket,cust.customer_id,cust.customer_name;
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_charge_trend(date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_fleet_detailed_discharge_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems
 		RETURN QUERY
        SELECT sd.bucket,cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )       -- Filter by date range
        GROUP BY sd.bucket,cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
		ORDER BY sd.bucket,cust.customer_id,cust.customer_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems
 	RETURN QUERY
	SELECT sd.bucket,cust.customer_id,cust.customer_name, sum(CASE WHEN sd.step_type_id=3   THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
		FROM  meta.vw_string s
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_system sys ON s.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )    -- Filter by date range
        GROUP BY sd.bucket,cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		ORDER BY sd.bucket,cust.customer_id,cust.customer_name;
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_discharge_trend(date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_fleet_detailed_duration_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems
		RETURN QUERY
        SELECT
             sd.bucket,cust.customer_id,cust.customer_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        	WHERE
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range and discharge step type
         	GROUP BY sd.bucket,cust.customer_id,cust.customer_name   -- Group by time window and customer attributes
			ORDER BY sd.bucket,cust.customer_id,cust.customer_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems
 	RETURN QUERY
            SELECT
             	sd.bucket,cust.customer_id,cust.customer_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        	JOIN meta.vw_string  st ON st.string_id = sd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        	WHERE
				sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )       -- Filter by date range and discharge step type
         	GROUP BY sd.bucket,cust.customer_id,cust.customer_name    -- Group by time window and customer attributes
			ORDER BY sd.bucket,cust.customer_id,cust.customer_name;
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_detailed_duration_trend(date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_soc_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems
		RETURN QUERY
        SELECT bdd.bucket,cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(Max(bdd.soc_max),1) AS soc_max
        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly soc data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY bdd.bucket,cust.customer_id,cust.customer_name -- Group by time window and customer attributes
		ORDER BY bdd.bucket,cust.customer_id,cust.customer_name;
	END IF;

	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems
	IF in_time_bucket != 'hourly' then
    	RETURN QUERY
	        SELECT bdd.bucket,cust.customer_id,cust.customer_name, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
			WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

	       GROUP BY bdd.bucket,cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY bdd.bucket,cust.customer_id,cust.customer_name;
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_detailed_soc_trend(date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_fleet_detailed_temperature_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, customer_id integer, customer_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated temperature data for the all systems
		RETURN QUERY
        SELECT bdd.bucket,cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id
        JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY bdd.bucket,cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY bdd.bucket,cust.customer_id,cust.customer_name;

	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all systems
    	RETURN QUERY
	        SELECT bdd.bucket,cust.customer_id,cust.customer_name, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id
        	JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id

	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket,cust.customer_id,cust.customer_name  -- Group by time window and customer attributes
		   ORDER BY bdd.bucket,cust.customer_id,cust.customer_name;
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_detailed_temperature_trend(date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_fleet_duration_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
        SELECT
             sd.bucket, ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )
         GROUP BY sd.bucket  ; -- Group results by time bucket

ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
         SELECT
             sd.bucket, ROUND(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE sd.step_type_id=3  AND   -- Filter by discharge step type
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )
         GROUP BY sd.bucket  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_duration_trend(date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_fleet_discharge_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s
		JOIN tsdata.step_hourly sd on s.string_id=sd.string_id -- Get hourly step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE
			sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )        -- Filter by date range
        GROUP BY sd.bucket;  -- Group results by time bucket
ELSE
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
 	RETURN QUERY
	--Calculate sum of discharge energy when the  step type is discharge
	SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric  AS total_energy_discharged
        FROM  meta.vw_string s
		JOIN tsdata.step_daily sd on s.string_id=sd.string_id -- Get daily step duration data from Materialized view
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		WHERE
			sd.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )          -- Filter by date range
        GROUP BY sd.bucket;  -- Group results by time bucket
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_discharge_trend(date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_fleet_runtime_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_discharge_run_time numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step run time data
	    RETURN QUERY
			--Calculate sum of duration for all systems
	        SELECT
	             sd.bucket, round(SUM(total_duration),1) AS run_time
	        FROM
	            tsdata.step_hourly sd  -- Get hourly step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
			--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE  sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range
	         GROUP BY sd.bucket  ;  -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily step run time data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	 		--Calculate sum of duration for all systems
	        SELECT
	             sd.bucket, round(SUM(total_duration),1) AS run_time
	        FROM
	            tsdata.step_daily sd -- Get daily step data from Materialized view
	        JOIN meta.vw_string str ON sd.string_id = str.string_id
	        --JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
	        WHERE   sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range
	         GROUP BY sd.bucket  ; -- Group results by time bucket
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_runtime_trend(date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_fleet_soc_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

        GROUP BY bdd.bucket;  -- Group results by time bucket
	ELSE
	    RETURN QUERY
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket;  -- Group results by time bucket
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_soc_trend(date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_fleet_temperature_trend(in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY

	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd   -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket;  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
        FROM tsdata.temperature_data_daily bdd   -- Get daily temperature data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY bdd.bucket;  -- Group results by time bucket
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_temperature_trend(date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_system_charge_trend(in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_charged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step charge energy data
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type  charge
        SELECT sd.bucket,
		sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM tsdata.step_hourly sd -- Get hourly step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY sd.bucket; -- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily step charge energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of charge energy when the  step type charge
		SELECT sd.bucket,
		sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_charged
        FROM tsdata.step_daily sd -- Get daily step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY sd.bucket; -- Group results by time bucket
      END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_charge_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_system_discharge_trend(in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step discharge energy data
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=3 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM tsdata.step_hourly sd -- Get hourly step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY sd.bucket; -- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily step discharge energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
		SELECT sd.bucket, sum(CASE WHEN sd.step_type_id=3 THEN sd.energy_sum ELSE 0 END)::numeric AS total_energy_discharged
        FROM tsdata.step_daily sd -- Get daily step duration data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id  -- Join to system view and filter on desired system id
        WHERE
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

        GROUP BY sd.bucket; -- Group results by time bucket
      END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_discharge_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_system_duration_trend(in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             sd.bucket, round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
		--	JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
		WHERE sd.step_type_id=3  and sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )-- Filter by discharge step type
         GROUP BY sd.bucket  ; -- Group results by time bucket

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             sd.bucket, round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
		WHERE sd.step_type_id=3 and sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by discharge step type
         GROUP BY sd.bucket  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_duration_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_system_soc_trend(in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
			--Calculate average,Minimum and maximum SOC rounded to 1
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

	        GROUP BY bdd.bucket;-- Group results by time bucket
	ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
			--Calculate average,Minimum and maximum soc rounded to 1
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id   -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

	        GROUP BY bdd.bucket;-- Group results by time bucket
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_soc_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_system_temperature_trend(in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
			--Calculate average,Minimum and maximum temperature rounded to 1
        	SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

	        GROUP BY bdd.bucket; -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
			--Calculate average,Minimum and maximum temperature rounded to 1
	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id -- Join String view to MV on string Id
			JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.system_id = in_system_id -- Join to system view and filter on desired system id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

	        GROUP BY bdd.bucket;-- Group results by time bucket
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_temperature_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_detailed_discharge_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_energy_discharged numeric, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all strings of a group
	IF in_time_bucket = 'hourly' then
 		RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate sum of energy
        SELECT bdd.bucket,(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
			 gh.l1_group_name as group_type, SUM(bdd.energy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_hourly bdd  -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group
	    WHERE
	        bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range

	    GROUP BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all strings of a group
 	RETURN QUERY
	-- Combine group name with zero-padded instance number as group name and aggregate sum of energy
	SELECT bdd.bucket,(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
			 gh.l1_group_name as group_type, SUM(bdd.energy_sum) AS total_energy_discharged, gh.is_leaf
        FROM tsdata.step_daily bdd   -- Get daily step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group
	    WHERE
	         bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	    GROUP BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance, gh.is_leaf  -- Group by time window and group attributes
	    ORDER BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance, gh.is_leaf;
 END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_discharge_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_detailed_duration_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge duration data for the all strings of a group
    IF in_time_bucket = 'hourly' then
		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             sd.bucket,(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
			 gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	    GROUP BY sd.bucket,gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	    ORDER BY sd.bucket,gh.l1_group_name,gh.l1_group_instance;

ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge duration data for the all strings of a group
 		RETURN QUERY
		-- Combine group name with zero-padded instance number  as group name and aggregate avg of discharge duration
        SELECT
             sd.bucket,(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
					gh.l1_group_name as group_type, round(AVG(sd.avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		Join api.get_group_hierarchy(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id  --join on function to get string detailes for given group
	    WHERE
	          sd.step_type_id=3  AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	    GROUP BY sd.bucket,gh.l1_group_name,gh.l1_group_instance   -- Group by time window and group attributes
	    ORDER BY sd.bucket,gh.l1_group_name,gh.l1_group_instance;
END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_detailed_duration_trend(int4, int4, date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_group_discharge_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
 	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all strings of a group
	IF in_time_bucket = 'hourly' then
 		RETURN QUERY
        SELECT bdd.bucket, SUM(bdd.energy_sum) AS total_energy_discharged
        FROM tsdata.step_hourly bdd    -- Get hourly step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id --join on function to get string detailes for given group
	    WHERE
	          bdd.step_type_id=3 AND bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	    GROUP BY bdd.bucket  -- Group by time window
		ORDER BY bdd.bucket;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all strings of a group
 	RETURN QUERY
	SELECT bdd.bucket, SUM(bdd.energy_sum) AS total_energy_discharged
        FROM tsdata.step_daily bdd    -- Get daily step discharge data from Materialized view
		JOIN meta.vw_string  st ON st.string_id = bdd.string_id
		--JOIN meta.step_types styp ON bdd.step_type_id = styp.step_type_id
		Join api.get_group_details(in_group_id,in_system_id )gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	    WHERE
	          bdd.step_type_id=3  AND bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	    GROUP BY bdd.bucket  -- Group by time window
		ORDER BY bdd.bucket;
 END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_discharge_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_detailed_soc_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all strings of a group
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT bdd.bucket, (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
					gh.l1_group_name as group_type,ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min,
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd  -- Get hourly soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance;
	END IF;

	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all strings of a group
	IF in_time_bucket != 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of soc
	        SELECT bdd.bucket,(gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
					gh.l1_group_name as group_type, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min,
					ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd   -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance;
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_soc_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_detailed_temperature_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated tempertaure data for the all strings of a group
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
        	SELECT bdd.bucket,  (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg,
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd -- Get hourly temp data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id ) gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )   -- Filter by date range

	        GROUP BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance;
	ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated temperature data for the all strings of a group
	    RETURN QUERY
		 -- Combine group name with zero-padded instance number  as group name and aggregate of temp
	        SELECT bdd.bucket,  (gh.l1_group_name||' '|| LPAD(gh.l1_group_instance::TEXT, 2, '0')) as group_name,
					gh.l1_group_name as group_type,ROUND(AVG(bdd.temp_avg),1) AS temp_avg,
					ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
			FROM tsdata.temperature_data_daily bdd  -- Get daily soc data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id
			Join api.get_group_hierarchy(in_group_id, in_system_id )gh on st.group_id=gh.leaf_group_id   --join on function to get string detailes for given group
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )   -- Filter by date range

	        GROUP BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance  -- Group by time window and group attributes
	        ORDER BY bdd.bucket,gh.l1_group_name,gh.l1_group_instance;
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_temperature_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_duration_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
        SELECT
             sd.bucket, round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_hourly sd  -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id --join strings with leaf group id
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by discharge step type

	    GROUP BY sd.bucket -- Group results by time bucket
		ORDER BY sd.bucket;

ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
        SELECT
             sd.bucket, round(AVG(sd.avg_duration),1) AS avg_discharge_duration --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id  --join strings with leaf group id
	    WHERE
	           sd.step_type_id=3 AND sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by discharge step type

	    GROUP BY sd.bucket  -- Group results by time bucket
		ORDER BY sd.bucket;
END IF;
END;
$function$
;

-- Permissions


GRANT ALL ON FUNCTION api.get_group_duration_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_group_soc_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket  -- Group results by time bucket
			ORDER BY bdd.bucket;
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd  -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on stringid
			Join api.get_group_details(in_group_id,in_system_id ) gh on st.group_id=gh.leaf_group_id  --get group details on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket  -- Group results by time bucket
			ORDER BY bdd.bucket;
	END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_soc_trend(int4, int4, date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_group_temperature_trend(in_group_id integer, in_system_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
        	SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  ) gh on st.group_id=gh.leaf_group_id --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket   -- Group results by time bucket
			ORDER BY bdd.bucket;
	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id  -- Join String view to MV on string Id
			Join api.get_group_details(in_group_id, in_system_id  )gh on st.group_id=gh.leaf_group_id  --get group details join on leaf_group_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket   -- Group results by time bucket
			ORDER BY bdd.bucket;
	END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_temperature_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_pbu_current_trend(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_current numeric, min_current numeric, max_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly current data
	        SELECT bdd.bucket, ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_hourly_pbu bdd   -- Get hourly current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )   --filter by date range

	        GROUP BY bdd.bucket;   -- Group results by time bucket
	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily current data
    -- (Triggers for any value other than 'hourly')
	        SELECT bdd.bucket, ROUND(AVG(bdd.current_avg[in_pbu_position]),1) AS current_avg, ROUND(MIN(bdd.current_min[in_pbu_position]),1) AS current_min, ROUND(MIN(bdd.current_max[in_pbu_position]),1) AS current_max
	        FROM tsdata.current_data_daily_pbu bdd   -- Get daily current data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )   --filter by date range

	        GROUP BY bdd.bucket;    -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_current_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_pbu_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_hourly_pbu bdd  -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket;  -- Group results by time bucket
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg[in_pbu_position]),1) AS soc_avg, ROUND(MIN(bdd.soc_min[in_pbu_position]),1) AS soc_min, ROUND(MAX(bdd.soc_max[in_pbu_position]),1) AS soc_max
	        FROM tsdata.soc_data_daily_pbu bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_soc_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_pbu_temperature_trend(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY

	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_hourly_pbu bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id   -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket;  -- Group results by time bucket

	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg[in_pbu_position]),1) AS temp_avg, ROUND(MIN(bdd.temp_min[in_pbu_position]),1) AS temp_min, ROUND(MAX(bdd.temp_max[in_pbu_position]),1) AS temp_max
	        FROM tsdata.temperature_data_daily_pbu bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range

	        GROUP BY bdd.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_temperature_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_pbu_voltage_trend(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_voltage numeric, min_voltage numeric, max_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	        SELECT vdd.bucket, ROUND(AVG(vdd.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdd.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdd.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_hourly_pbu vdd   -- Get hourly voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  --filter by date range

	        GROUP BY vdd.bucket;  -- Group results by time bucket
	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	        SELECT vdh.bucket, ROUND(AVG(vdh.voltage_avg[in_pbu_position]),1) AS voltage_avg, ROUND(MIN(vdh.voltage_min[in_pbu_position]),1) AS voltage_min, ROUND(MIN(vdh.voltage_max[in_pbu_position]),1) AS voltage_max
	        FROM tsdata.voltage_data_daily_pbu vdh    -- Get daily voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdh.string_id and st.string_id = in_string_id
	        WHERE
	            vdh.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  --filter by date range

	        GROUP BY vdh.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_voltage_trend(int4, int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_detailed_power_voltage_current_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, sum_voltage numeric, avg_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,  -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname, -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
		)
	SELECT
    	dph.bucket,
    	sp.pbuname,
		sp.pbu_position,
		-- Access voltage array by PBU position index, average across period
     	Round(AVG(dph.voltage_avg[sp.soc_index]),1) as voltage_value,
		-- Average current measurement for the string
	    Round(AVG(dph.string_current_avg),1) as current_value,
		 -- Calculate power as (voltage * current) per PBU
	    Round(AVG(dph.voltage_avg[sp.soc_index]*dph.string_current_avg),1) as power_value

	FROM
    	strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.voltage_data_hourly_pbu dph
    ON sp.string_id = dph.string_id
    AND dph.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
    GROUP BY dph.bucket,sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY dph.bucket,sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with
		strings_with_pbu as (
		-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,  -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)  -- Generate 28 PBU positions per string
		        WHERE string_id=in_string_id
		)
	SELECT
	    dp.bucket,
	    sp.pbuname,
		sp.pbu_position,
		-- Access voltage array by PBU position index, average across period
	     Round(AVG(dp.voltage_avg[sp.soc_index]),1) as voltage_value,
		-- Average current measurement for the string
	    Round(AVG(dp.string_current_avg),1) as current_value,
		-- Calculate power as (voltage * current) per PBU
	    Round(AVG(dp.voltage_avg[sp.soc_index]*dp.string_current_avg),1) as power_value
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.voltage_data_daily_pbu dp
	    ON sp.string_id = dp.string_id
	    AND dp.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )
	    GROUP BY dp.bucket,sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY dp.bucket,sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_power_voltage_current_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_detailed_soc_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_soc numeric, max_soc numeric, min_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,   -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
)
SELECT
    dph.bucket,
    sp.pbuname,
	sp.pbu_position,
	-- Access soc array by PBU position index, average across period
    Round(AVG(dph.soc_avg[sp.soc_index]),1) as soc_avg,
	-- Access soc array by PBU position index, maximum across period
	Round(MIN(dp.soc_max[sp.soc_index]),1)  as soc_max,
	-- Access soc array by PBU position index, minimum across period
	Round(MAX(dp.soc_min[sp.soc_index]),1)  as soc_min
FROM
    strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.soc_data_hourly_pbu dph
    ON sp.string_id = dph.string_id --filter by string id
    AND dph.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' ) --filter by date range
    GROUP BY dph.bucket,sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY dph.bucket,sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with
		strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,   -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    dp.bucket,
	    sp.pbuname,
		sp.pbu_position,
		-- Access soc array by PBU position index, average across period
	    Round(AVG(dp.soc_avg[sp.soc_index]),1) as soc_value,
		-- Access soc array by PBU position index, maximum across period
		Round(MIN(dp.soc_max[sp.soc_index]),1)  as soc_max,
		-- Access soc array by PBU position index, minimum across period
		Round(MAX(dp.soc_min[sp.soc_index]),1)  as soc_min


	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.soc_data_daily_pbu dp --
	    ON sp.string_id = dp.string_id  --filter by string id
	    AND dp.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )  --filter by date range
	    GROUP BY dp.bucket,sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY dp.bucket,sp.pbu_position,pbuname;

     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_soc_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_detailed_temperature_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_temp numeric, max_temp numeric, min_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
	    RETURN QUERY
	       	with
		strings_with_pbu as (
			-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index, -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    dp.bucket,
	    sp.pbuname,
		sp.pbu_position,
		-- Access temp array by PBU position index, average across period
	    Round(AVG(dp.temp_avg[sp.soc_index]),1) as avg_tmp,
		-- Access temp array by PBU position index, maximum across period
	    Round(MAX(dp.temp_min[sp.soc_index]),1)  as max_tmp,
		-- Access temp array by PBU position index, minimum across period
	    Round(MIN(dp.temp_max[sp.soc_index]),1)  as min_tmp
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.temperature_data_hourly_pbu dp
	    ON sp.string_id = dp.string_id   --filter by string id
	    AND dp.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )   --filter by date range
	    GROUP BY dp.bucket,sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY dp.bucket,sp.pbu_position,pbuname;

	-- (Triggers for any value other than 'hourly')
	ELSE
	    RETURN QUERY
	      	with
		strings_with_pbu as (
			-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,  -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,  -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    dp.bucket,
	    sp.pbuname,
		sp.pbu_position,
		-- Access temp array by PBU position index, average across period
	     Round(AVG(dp.temp_avg[sp.soc_index]),1) as avg_tmp,
		-- Access temp array by PBU position index, maximum across period
	    Round(MAX(dp.temp_min[sp.soc_index]),1)  as max_tmp,
		-- Access temp array by PBU position index, minimum across period
	    Round(MIN(dp.temp_max[sp.soc_index]),1)  as min_tmp
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.temperature_data_daily_pbu dp
	    ON sp.string_id = dp.string_id   --filter by string id
	    AND dp.bucket between in_start_date AND (in_end_date + INTERVAL '1 days' )   --filter by date range
	    GROUP BY dp.bucket,sp.pbu_position,pbuname   -- Group by time window and PBU attributes
	    order BY dp.bucket,sp.pbu_position,pbuname;
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_temperature_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_duration_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		--Calculate average duration rounded to 1
        SELECT
             sd.bucket, round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd   -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id  -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE sd.step_type_id  = 3 AND  -- Filter by discharge step type and date range
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )
			AND str.string_id = in_string_id
         GROUP BY sd.bucket  ; -- Group results by time bucket

ELSE
 	RETURN QUERY
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
        SELECT
             sd.bucket, round(AVG(avg_duration),1) AS avg_discharge_duration  --Calculate average duration rounded to 1
        FROM
            tsdata.step_daily sd  -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id -- Join String view to MV on string Id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
        WHERE sd.step_type_id  = 3 AND -- Filter by discharge step type and date range
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )
			AND str.string_id = in_string_id
         GROUP BY sd.bucket  ; -- Group results by time bucket
END IF;
            END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_duration_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_power_voltage_current_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric, sum_power numeric, avg_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT sph.bucket, ROUND(SUM(sph.string_power),2) AS string_power_sum, ROUND(SUM(sph.string_voltage_sum),2) AS string_voltage_sum, ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) --filter by date range

	        GROUP BY sph.bucket;  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT spd.bucket, ROUND(SUM(spd.string_power),2) AS string_power_sum, ROUND(SUM(spd.string_voltage_sum),2) AS string_voltage_sum, ROUND(AVG(spd.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  --filter by date range

	        GROUP BY spd.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_power_voltage_current_trend(int4, date, date, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_string_soc_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd -- Get hourly SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket;  -- Group results by time bucket


	ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MAX(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd -- Get daily SOC data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )

	        GROUP BY bdd.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_soc_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_temperature_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly temperature data
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_hourly bdd  -- Get hourly temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) --filter by date range

	        GROUP BY bdd.bucket;  -- Group results by time bucket


	ELSE
	-- Default case: return aggregated daily temperature data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.temp_avg),1) AS temp_avg, ROUND(MIN(bdd.temp_min),1) AS temp_min, ROUND(MAX(bdd.temp_max),1) AS temp_max
	        FROM tsdata.temperature_data_daily bdd  -- Get daily temperature data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = bdd.string_id and st.string_id = in_string_id  -- Join String view to MV and filter on string Id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) --filter by date range

	        GROUP BY bdd.bucket;  -- Group results by time bucket
     END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_temperature_trend(int4, date, date, varchar) TO customer_role;

CREATE OR REPLACE FUNCTION api.get_string_discharge_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_discharge_energy numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage energy data
		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             sd.bucket, round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_hourly sd   -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' ) -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY sd.bucket  ;  -- Group results by time bucket

ELSE
		-- Default case: return aggregated daily step dischage energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             sd.bucket, round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_daily sd   -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND (in_end_date + INTERVAL '1 days' )  -- Filter by date range
			AND str.string_id = in_string_id   --filter on input string id
         GROUP BY sd.bucket  ; -- Group results by time bucket
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_discharge_trend(int4, date, date, varchar) TO customer_role;
