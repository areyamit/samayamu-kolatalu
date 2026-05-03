-- GENERATED from release/V53.txt. Do not edit it manually.

-- >>> api_endpoints/overview/api__get_fleet_summary.sql
DROP FUNCTION IF EXISTS api.get_fleet_summary(date, date);

CREATE OR REPLACE FUNCTION api.get_fleet_summary(in_start_date date, in_end_date date)
 RETURNS TABLE(count_customer bigint, count_system bigint, sum_nameplate numeric, global_discharge_energy numeric, global_charge_energy numeric, average_discharge_duration numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric, min_temperature numeric, min_temperature_system_id integer, max_temperature numeric, max_temperature_system_id integer, avg_temperature numeric)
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
				where sd.step_type_id=3  and sd.bucket between in_start_date AND in_end_date
			),
			step_data_chr as (
				select 
		   			(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
		   			SUM(ABS(avg_duration))::bigint  as total_duration
				from  meta.vw_string s
				join tsdata.step_daily sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
				where sd.bucket between in_start_date AND in_end_date
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_data as (
				
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max,str.system_id
				from meta.strings str
				join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
 				JOIN meta.vw_system s ON str.system_id =s.system_id
				where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND in_end_date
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
						soh.clock_time between (in_end_date - INTERVAL '1 days' ) and in_end_date 
					order by soh.string_id, soh.clock_time desc 
			),
			-- Aggregate SOH metrics across all strings
			soh_data as(
					select Round(avg(soh_latest),2)  as avg_soh,Round(min(soh_latest),2) as min_soh ,Round(max(soh_latest),2) as max_soh
					from soh_latest
			)*/
			
			soh_data as(
					select 0.0  as avg_soh, 0.0 as min_soh ,0.0 as max_soh
					
			),

			-- Latest temperature for each string
temp_latest AS (
    SELECT DISTINCT ON (td.string_id)
        td.string_id,
        td.bucket,
        td.temp_avg,
        td.temp_min,
        td.temp_max,
        str.system_id
    FROM meta.strings str
    JOIN tsdata.temperature_data_minute td 
        ON str.string_id = td.string_id
    WHERE td.bucket BETWEEN in_start_date::timestamp AND in_end_date::timestamp
    ORDER BY td.string_id, td.bucket DESC
),

-- Snapshot min & max temperature across strings
-- Snapshot min & max temperature across strings
temp_agg AS (
    SELECT 
        MIN(temp_min) AS min_temperature,
        MAX(temp_max) AS max_temperature
    FROM temp_latest
),

-- System with lowest latest temperature
temp_min_system AS (
    SELECT 
        t.system_id AS min_temperature_system_id
    FROM temp_latest t
    ORDER BY t.temp_min ASC, t.bucket DESC
    LIMIT 1
),

-- System with highest latest temperature
temp_max_system AS (
    SELECT 
        t.system_id AS max_temperature_system_id
    FROM temp_latest t
    ORDER BY t.temp_max DESC, t.bucket DESC
    LIMIT 1
),

temp_avg_data AS (
    SELECT ROUND(AVG(temp_avg), 2) AS avg_temperature
    FROM temp_latest
)

			
			-- Final aggregated output combining all metrics
	        select cc.customer_count,sc.system_count, ns.total_nameplateenergy,Round(stp.global_discharge_energy,2),Round(stpc.global_charge_energy,2),
	        	   stp.global_discharge_duration,stp.percent_less_than_4,stp.percent_between_4_and_6,stp.percent_between_6_and_10,
	        	   stp.percent_greater_than_10,stpc.total_duration, seer.total_stored_energy,
				   asd.avg_soc,asd.min_soc,asd.max_soc,sohd.avg_soh,sohd.min_soh,sohd.max_soh,tagg.min_temperature::numeric,
tmins.min_temperature_system_id,
tagg.max_temperature::numeric,
tmaxs.max_temperature_system_id,
tavg.avg_temperature


			from customer_count cc ,agg_soc_data asd,system_count sc,nameplate_sum ns ,step_data stp,soh_data sohd,avg_storedenergy seer, step_data_chr stpc,temp_agg tagg,
			temp_min_system tmins,temp_max_system tmaxs,temp_avg_data tavg;

 END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_summary(date, date) TO customer_role;
-- >>> api_endpoints/system/api__get_system_summary.sql
DROP FUNCTION IF EXISTS api.get_system_summary(int4, date, date);

-- DROP FUNCTION api.get_system_summary(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_system_summary(in_system_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(count_child bigint, child_group_name text, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_events bigint, count_string_charging bigint, count_string_discharging bigint, system_status text, connection_status text, min_temperature numeric, min_temperature_string integer, max_temperature numeric, max_temperature_string integer, avg_temperature numeric, last_data_entry timestamp with time zone)
 LANGUAGE plpgsql
AS $function$

BEGIN 
 	
RETURN QUERY 
-- Count child groups-level 1 in the system 
with group_count  AS (
     SELECT  COUNT(*)::bigint AS child_count,gt.group_name as child_group_name   
	FROM meta.group_levels p
    join meta.group_types gt on p.group_type_id=gt.group_type_id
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
	where v.bucket between (in_end_date - INTERVAL '1 days' ) AND in_end_date
	order by v.string_id, v.bucket desc
),
string_latest_realtime AS (
    SELECT DISTINCT ON (v.string_id)
        v.string_id,
        v.string_power
    FROM tsdata.string_power_minute v
    JOIN system_strings s ON s.string_id = v.string_id
    ORDER BY v.string_id, v.bucket DESC
),
-- Count active/inactive strings based on current readings
final_string_active_count as (
	select count(string_current_avg) FILTER (WHERE string_current_avg != 0) as string_active_count,
	count(string_current_avg) FILTER (WHERE string_current_avg = 0) as string_inactive_count
 		--sum(CASE WHEN string_power > 0 THEN 1 ELSE 0 END)::bigint  AS count_string_discharging,
		--sum(CASE WHEN string_power < 0 THEN 1 ELSE 0 END)::bigint  AS count_string_charging
	from string_latest
),
string_chg_dischg AS (
    SELECT
        SUM(CASE WHEN string_power > 0 THEN 1 ELSE 0 END)::bigint AS count_string_discharging,
        SUM(CASE WHEN string_power < 0 THEN 1 ELSE 0 END)::bigint AS count_string_charging
    FROM string_latest_realtime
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
	where sd.step_type_id=3  and sd.bucket between in_start_date AND in_end_date
),
step_data_chr as (
	select 
		 (sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))/1000::numeric AS global_charge_energy,
		 SUM(ABS(avg_duration))::bigint  as total_duration
	from  system_strings s
	join tsdata.step_daily sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
	where sd.bucket between in_start_date AND in_end_date
),
-- Get latest State of Charge (SOC) data for each string
soc_data as (	
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
			tdh.soc_min,tdh.soc_max,((s.nameplate_energy*tdh.soc_avg )/100) as stored_energy
	from system_strings str
	join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
	JOIN meta.vw_system s ON str.system_id =s.system_id
	where tdh.bucket between (in_end_date - INTERVAL '1 days' ) AND in_end_date
	order by tdh.string_id, tdh.bucket desc
),
-- Aggregate SOC metrics across all strings
agg_soc_data as (
	select Round(avg(soc_avg),2)  as avg_soc,Round(min(soc_min),2) as min_soc,Round(max(soc_max),2) as max_soc, 
		   Round(avg(stored_energy),2) as total_stored_energy
	from soc_data
),
-- Latest temperature per string for this system (using view only)
temp_latest AS (
    SELECT DISTINCT ON (t.string_id)
        t.string_id,
        t.bucket,
        t.temp_avg,
        t.temp_min,
        t.temp_max
    FROM tsdata.temperature_data_minute t
    JOIN system_strings s ON s.string_id = t.string_id
    ORDER BY t.string_id, t.bucket DESC
),

-- Min / Max / Avg temperature across latest readings
temp_agg AS (
    SELECT
        MIN(temp_min)::numeric AS min_temperature,
        MAX(temp_max)::numeric AS max_temperature,
        ROUND(AVG(temp_avg), 2)::numeric AS avg_temperature
    FROM temp_latest
),


-- String with minimum latest temperature
temp_min_string AS (
    SELECT string_id AS min_temperature_string
    FROM temp_latest
    ORDER BY temp_min ASC, bucket DESC
    LIMIT 1
),

-- String with maximum latest temperature
temp_max_string AS (
    SELECT string_id AS max_temperature_string
    FROM temp_latest
    ORDER BY temp_max DESC, bucket DESC
    LIMIT 1
),

-- Latest data timestamp across SoC, Temperature, and Power views
last_data_entry AS (
    SELECT GREATEST(
        (SELECT MAX(bucket) FROM tsdata.soc_data_minute_avg s JOIN system_strings ss ON ss.string_id = s.string_id),
        (SELECT MAX(bucket) FROM tsdata.temperature_data_minute t JOIN system_strings ss ON ss.string_id = t.string_id),
        (SELECT MAX(bucket) FROM tsdata.string_power_minute p JOIN system_strings ss ON ss.string_id = p.string_id)
    ) AS last_entry
)

-- Final aggregated output combining all metrics
 select gc.child_count,gc.child_group_name,strc.string_count, sac.string_active_count,  sac.string_inactive_count,
		ns.total_nameplate_energy, asd.total_stored_energy, asd.avg_soc,asd.min_soc,asd.max_soc ,
		round(stp.global_discharge_energy,2),round(stpc.global_charge_energy,2),
		stp.percent_less_than_4,stp.percent_between_4_and_6,stp.percent_between_6_and_10,
		stp.percent_greater_than_10,stpc.total_duration, stp.global_discharge_duration,fec.fault_count,
		fec.warning_count,	COALESCE(fec.fault_count + fec.warning_count,0) as event_count,
		CASE
			WHEN lde.last_entry < now() - interval '15 minutes' THEN '0'
			ELSE scd.count_string_charging
		END AS count_string_charging,
		CASE
			WHEN lde.last_entry < now() - interval '15 minutes' THEN '0'
			ELSE scd.count_string_discharging
		END AS count_string_discharging,
		CASE
			WHEN lde.last_entry < now() - interval '15 minutes' THEN 'Unknown'
		    WHEN scd.count_string_charging > scd.count_string_discharging 
		        THEN 'Charging'
			WHEN scd.count_string_charging < scd.count_string_discharging 
		        THEN 'Discharging'
		    ELSE 
		        'Resting'  
		END AS system_status,
		
		CASE 
			WHEN lde.last_entry < now() - interval '15 minutes' THEN 'Offline'
		    WHEN sac.string_active_count >= sac.string_inactive_count 
		        THEN 'Online'
		    ELSE 
		        'Offline'
		END AS connection_status,
		tagg.min_temperature,tmins.min_temperature_string,tagg.max_temperature,tmaxs.max_temperature_string,
		tagg.avg_temperature,lde.last_entry

 from agg_soc_data asd,string_count strc,customer_nameplate_sum ns ,step_data stp,
		final_string_active_count sac,string_chg_dischg scd,final_event_count fec, group_count gc, step_data_chr stpc,
		temp_agg tagg,temp_min_string tmins,temp_max_string tmaxs,last_data_entry lde;


 END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_summary(int4, date, date) TO customer_role;

-- >>> api_endpoints/pbu/api__get_pbu_detailed_power_voltage_current_trend.sql
-- DROP FUNCTION api.get_pbu_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_power_voltage_current_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, voltage numeric, power numeric, current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
			ROUND(AVG(v.voltage), 1) AS voltage,
		    ROUND(AVG(v.voltage * bdd.string_current), 1) AS power,
		    ROUND(AVG(bdd.string_current), 2) AS current
            
        FROM tsdata.voltage_current_data_minute_pbu_sensor bdd
		CROSS JOIN LATERAL (
		    SELECT CASE in_pbu_position
		        WHEN 1  THEN bdd.voltage01
		        WHEN 2  THEN bdd.voltage02
		        WHEN 3  THEN bdd.voltage03
		        WHEN 4  THEN bdd.voltage04
		        WHEN 5  THEN bdd.voltage05
		        WHEN 6  THEN bdd.voltage06
		        WHEN 7  THEN bdd.voltage07
		        WHEN 8  THEN bdd.voltage08
		        WHEN 9  THEN bdd.voltage09
		        WHEN 10 THEN bdd.voltage10
		        WHEN 11 THEN bdd.voltage11
		        WHEN 12 THEN bdd.voltage12
		        WHEN 13 THEN bdd.voltage13
		        WHEN 14 THEN bdd.voltage14
		        WHEN 15 THEN bdd.voltage15
		        WHEN 16 THEN bdd.voltage16
		        WHEN 17 THEN bdd.voltage17
		        WHEN 18 THEN bdd.voltage18
		        WHEN 19 THEN bdd.voltage19
		        WHEN 20 THEN bdd.voltage20
		        WHEN 21 THEN bdd.voltage21
		        WHEN 22 THEN bdd.voltage22
		        WHEN 23 THEN bdd.voltage23
		        WHEN 24 THEN bdd.voltage24
		        WHEN 25 THEN bdd.voltage25
		        WHEN 26 THEN bdd.voltage26
		        WHEN 27 THEN bdd.voltage27
		        WHEN 28 THEN bdd.voltage28
		    END AS voltage
		) v
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
			ROUND(AVG(v.voltage), 1) AS voltage,
		    ROUND(AVG(v.voltage * bdd.string_current), 1) AS power,
		    ROUND(AVG(bdd.string_current), 2) AS current
            
        FROM tsdata.voltage_current_data_hourly_pbu_sensor bdd
		CROSS JOIN LATERAL (
		    SELECT CASE in_pbu_position
		        WHEN 1  THEN bdd.voltage01
		        WHEN 2  THEN bdd.voltage02
		        WHEN 3  THEN bdd.voltage03
		        WHEN 4  THEN bdd.voltage04
		        WHEN 5  THEN bdd.voltage05
		        WHEN 6  THEN bdd.voltage06
		        WHEN 7  THEN bdd.voltage07
		        WHEN 8  THEN bdd.voltage08
		        WHEN 9  THEN bdd.voltage09
		        WHEN 10 THEN bdd.voltage10
		        WHEN 11 THEN bdd.voltage11
		        WHEN 12 THEN bdd.voltage12
		        WHEN 13 THEN bdd.voltage13
		        WHEN 14 THEN bdd.voltage14
		        WHEN 15 THEN bdd.voltage15
		        WHEN 16 THEN bdd.voltage16
		        WHEN 17 THEN bdd.voltage17
		        WHEN 18 THEN bdd.voltage18
		        WHEN 19 THEN bdd.voltage19
		        WHEN 20 THEN bdd.voltage20
		        WHEN 21 THEN bdd.voltage21
		        WHEN 22 THEN bdd.voltage22
		        WHEN 23 THEN bdd.voltage23
		        WHEN 24 THEN bdd.voltage24
		        WHEN 25 THEN bdd.voltage25
		        WHEN 26 THEN bdd.voltage26
		        WHEN 27 THEN bdd.voltage27
		        WHEN 28 THEN bdd.voltage28
		    END AS voltage
		) v
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
			ROUND(AVG(v.voltage), 1) AS voltage,
		    ROUND(AVG(v.voltage * bdd.string_current), 1) AS power,
		    ROUND(AVG(bdd.string_current), 2) AS current
            
        FROM tsdata.voltage_current_data_hourly_pbu_sensor bdd
		CROSS JOIN LATERAL (
		    SELECT CASE in_pbu_position
		        WHEN 1  THEN bdd.voltage01
		        WHEN 2  THEN bdd.voltage02
		        WHEN 3  THEN bdd.voltage03
		        WHEN 4  THEN bdd.voltage04
		        WHEN 5  THEN bdd.voltage05
		        WHEN 6  THEN bdd.voltage06
		        WHEN 7  THEN bdd.voltage07
		        WHEN 8  THEN bdd.voltage08
		        WHEN 9  THEN bdd.voltage09
		        WHEN 10 THEN bdd.voltage10
		        WHEN 11 THEN bdd.voltage11
		        WHEN 12 THEN bdd.voltage12
		        WHEN 13 THEN bdd.voltage13
		        WHEN 14 THEN bdd.voltage14
		        WHEN 15 THEN bdd.voltage15
		        WHEN 16 THEN bdd.voltage16
		        WHEN 17 THEN bdd.voltage17
		        WHEN 18 THEN bdd.voltage18
		        WHEN 19 THEN bdd.voltage19
		        WHEN 20 THEN bdd.voltage20
		        WHEN 21 THEN bdd.voltage21
		        WHEN 22 THEN bdd.voltage22
		        WHEN 23 THEN bdd.voltage23
		        WHEN 24 THEN bdd.voltage24
		        WHEN 25 THEN bdd.voltage25
		        WHEN 26 THEN bdd.voltage26
		        WHEN 27 THEN bdd.voltage27
		        WHEN 28 THEN bdd.voltage28
		    END AS voltage
		) v
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/pbu/api__get_pbu_detailed_soc_trend.sql
-- DROP FUNCTION api.get_pbu_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_soc_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_minute_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
            AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.soc01
                    WHEN 2  THEN bdd.soc02
                    WHEN 3  THEN bdd.soc03
                    WHEN 4  THEN bdd.soc04
                    WHEN 5  THEN bdd.soc05
                    WHEN 6  THEN bdd.soc06
                    WHEN 7  THEN bdd.soc07
                    WHEN 8  THEN bdd.soc08
                    WHEN 9  THEN bdd.soc09
                    WHEN 10 THEN bdd.soc10
                    WHEN 11 THEN bdd.soc11
                    WHEN 12 THEN bdd.soc12
                    WHEN 13 THEN bdd.soc13
                    WHEN 14 THEN bdd.soc14
                    WHEN 15 THEN bdd.soc15
                    WHEN 16 THEN bdd.soc16
                    WHEN 17 THEN bdd.soc17
                    WHEN 18 THEN bdd.soc18
                    WHEN 19 THEN bdd.soc19
                    WHEN 20 THEN bdd.soc20
                    WHEN 21 THEN bdd.soc21
                    WHEN 22 THEN bdd.soc22
                    WHEN 23 THEN bdd.soc23
                    WHEN 24 THEN bdd.soc24
                    WHEN 25 THEN bdd.soc25
                    WHEN 26 THEN bdd.soc26
                    WHEN 27 THEN bdd.soc27
                    WHEN 28 THEN bdd.soc28
                END
            ) AS soc
        FROM tsdata.soc_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_soc_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/pbu/api__get_pbu_detailed_temperature_trend.sql
-- DROP FUNCTION api.get_pbu_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_detailed_temperature_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sensor_location integer, temperature numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF in_time_bucket = 'minute' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('5 minutes', bdd.bucket, tz),
            bdd.sensor_location,
            Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_minute_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('5 minutes', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'hourly' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 hour', bdd.bucket, tz),
            bdd.sensor_location,
             Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 hour', bdd.bucket, tz), bdd.sensor_location;
	ELSIF in_time_bucket = 'daily' THEN
        RETURN QUERY
        SELECT
            time_bucket_gapfill('1 day', bdd.bucket, tz),
            bdd.sensor_location,
             Round(AVG(
                CASE in_pbu_position
                    WHEN 1  THEN bdd.temp01
                    WHEN 2  THEN bdd.temp02
                    WHEN 3  THEN bdd.temp03
                    WHEN 4  THEN bdd.temp04
                    WHEN 5  THEN bdd.temp05
                    WHEN 6  THEN bdd.temp06
                    WHEN 7  THEN bdd.temp07
                    WHEN 8  THEN bdd.temp08
                    WHEN 9  THEN bdd.temp09
                    WHEN 10 THEN bdd.temp10
                    WHEN 11 THEN bdd.temp11
                    WHEN 12 THEN bdd.temp12
                    WHEN 13 THEN bdd.temp13
                    WHEN 14 THEN bdd.temp14
                    WHEN 15 THEN bdd.temp15
                    WHEN 16 THEN bdd.temp16
                    WHEN 17 THEN bdd.temp17
                    WHEN 18 THEN bdd.temp18
                    WHEN 19 THEN bdd.temp19
                    WHEN 20 THEN bdd.temp20
                    WHEN 21 THEN bdd.temp21
                    WHEN 22 THEN bdd.temp22
                    WHEN 23 THEN bdd.temp23
                    WHEN 24 THEN bdd.temp24
                    WHEN 25 THEN bdd.temp25
                    WHEN 26 THEN bdd.temp26
                    WHEN 27 THEN bdd.temp27
                    WHEN 28 THEN bdd.temp28
                END
            ),1) AS temp
        FROM tsdata.temperature_data_hourly_pbu_sensor bdd
        WHERE bdd.string_id = in_string_id
          AND bdd.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY time_bucket_gapfill('1 day', bdd.bucket, tz), bdd.sensor_location;

	END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_detailed_temperature_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;