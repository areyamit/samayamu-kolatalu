-- GENERATED from release/V62.txt. Do not edit it manually.

-- >>> api_endpoints/customer/api__get_customer_summary.sql
--  DROP FUNCTION api.get_customer_summary(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_customer_summary(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_system bigint, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, cycle_count bigint, avg_efficiency numeric)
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
	where v.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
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
	select (sum(sd.energy_sum))::numeric AS global_discharge_energy,
		 Round(AVG(sd.avg_duration),2)::numeric AS global_discharge_duration,
		 ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 4 AND avg_duration< 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 6 AND avg_duration<10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
         ROUND(100.0 * SUM(CASE WHEN avg_duration >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10
	from  customer_strings s 
	join tsdata.step_hourly sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
	where sd.step_type_id=3  and sd.bucket between in_start_date AND in_end_date
),
step_data_chr as (
	select 
			 (sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))::numeric AS global_charge_energy,
		 SUM(ABS(avg_duration))::bigint  as total_duration
	from  customer_strings s
	join tsdata.step_hourly sd on s.string_id=sd.string_id
	--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
	where sd.bucket between in_start_date AND in_end_date
),
-- Get latest State of Charge (SOC) data for each string
soc_data as (	
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
			tdh.soc_min,tdh.soc_max,str.system_id
	from customer_strings str
	join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
	JOIN meta.vw_system s ON str.system_id =s.system_id
	where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
	order by tdh.string_id, tdh.bucket desc
),

str_energy as(
	select (avg(soc_avg)*s.nameplate_energy )/100 as stored_energy
	from soc_data sc
	JOIN meta.vw_system s ON sc.system_id =s.system_id 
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

cycle_data AS (
    SELECT 
        COUNT(*)::bigint            AS cycle_count,
        ROUND(100.0 * AVG(sc.efficiency),2) AS avg_efficiency
    FROM tsdata.system_cycle sc
    JOIN meta.vw_system s 
         ON sc.system_id = s.system_id
    WHERE s.customer_id = in_customer_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date
)
-- Final aggregated output combining all metrics
 select sc.system_count,strc.string_count, sac.string_active_count,  sac.string_inactive_count,
		ns.total_nameplate_energy, seer.total_stored_energy, asd.avg_soc,asd.min_soc,asd.max_soc ,
		Round(stp.global_discharge_energy,2),Round(stpc.global_charge_energy,2),
		stp.percent_less_than_4,stp.percent_between_4_and_6,stp.percent_between_6_and_10,
		stp.percent_greater_than_10,stpc.total_duration, stp.global_discharge_duration,
cd.cycle_count,
cd.avg_efficiency	   
 from agg_soc_data asd,system_count sc,string_count strc,customer_nameplate_sum ns ,step_data stp,final_string_active_count sac, avg_storedenergy seer, step_data_chr stpc,cycle_data cd;

 END;
$function$
;




GRANT ALL ON FUNCTION api.get_customer_summary(int4, timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_summary.sql
-- DROP FUNCTION api.get_fleet_summary(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_summary(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_customer bigint, count_system bigint, sum_nameplate numeric, global_discharge_energy numeric, global_charge_energy numeric, average_discharge_duration numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric, min_temperature numeric, min_temperature_system_id integer, max_temperature numeric, max_temperature_system_id integer, avg_temperature numeric, total_strings bigint, online_strings bigint, active_strings bigint, cycle_count bigint, avg_efficiency numeric)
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
				select (sum(sd.energy_sum))::numeric AS global_discharge_energy,
					   Round(AVG(sd.avg_duration),2)::numeric AS global_discharge_duration,
					   ROUND(100.0 * SUM(CASE WHEN avg_duration < 4 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_less_than_4,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 4 AND avg_duration< 6 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_4_and_6,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 6 AND avg_duration<10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_between_6_and_10,
            		   ROUND(100.0 * SUM(CASE WHEN avg_duration >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percent_greater_than_10
				from  meta.vw_string s 
				join tsdata.step_hourly sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
				where sd.step_type_id=3  and sd.bucket between in_start_date AND in_end_date
			),
			step_data_chr as (
				select 
						(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))::numeric AS global_charge_energy,
		   			SUM(ABS(avg_duration))::bigint  as total_duration
				from  meta.vw_string s
				join tsdata.step_hourly sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
				where sd.bucket between in_start_date AND in_end_date
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_data as (
				
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max,str.system_id
				from meta.vw_string str
				join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
 				JOIN meta.vw_system s ON str.system_id =s.system_id
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
			),
			str_energy as(
				select (avg(soc_avg)*s.nameplate_energy )/100 as stored_energy
				from soc_data sc
				JOIN meta.vw_system s ON sc.system_id =s.system_id 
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
			-- String count
			total_strings AS (
			    SELECT COUNT(*) AS total_strings
			    FROM meta.vw_string
			),

			online_strings AS (
			    SELECT COUNT(DISTINCT sp.string_id) AS online_strings
			    FROM meta.vw_string s
			    JOIN tsdata.string_power_minute sp 
			         ON s.string_id = sp.string_id
			    WHERE sp.bucket >= NOW() - INTERVAL '15 minutes'
			),
			active_strings AS (
			    SELECT COUNT(DISTINCT sp.string_id) AS active_strings
			    FROM meta.vw_string s
			    JOIN tsdata.string_power_minute sp 
			         ON s.string_id = sp.string_id
			    WHERE sp.bucket >= NOW() - INTERVAL '15 minutes'
			      AND sp.string_current_avg IS NOT NULL
			      AND sp.string_current_avg <> 0
			),
			cycle_data AS (
			    SELECT 
			        COUNT(*)::bigint           AS cycle_count,
			        ROUND(100.0 * AVG(sc.efficiency),2)::numeric AS avg_efficiency
			    FROM tsdata.system_cycle sc
			    JOIN meta.vw_system s 
			         ON sc.system_id = s.system_id
			    WHERE sc.start_time BETWEEN in_start_date AND in_end_date
			      AND sc.completed = TRUE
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
    FROM meta.vw_string str
    JOIN tsdata.temperature_data_minute td 
        ON str.string_id = td.string_id
    WHERE td.bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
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
	      SELECT
    cc.customer_count        AS count_customer,
    sc.system_count          AS count_system,
    ns.total_nameplateenergy AS sum_nameplate,

    ROUND(sd.global_discharge_energy, 2) AS global_discharge_energy,
    ROUND(stpc.global_charge_energy, 2)  AS global_charge_energy,

    sd.global_discharge_duration          AS average_discharge_duration,
    sd.percent_less_than_4,
    sd.percent_between_4_and_6,
    sd.percent_between_6_and_10,
    sd.percent_greater_than_10,

    stpc.total_duration       AS global_run_time_hours,
    seer.total_stored_energy,

    asd.avg_soc,
    asd.min_soc,
    asd.max_soc,

    sohd.avg_soh,
    sohd.min_soh,
    sohd.max_soh,

    COALESCE(tagg.min_temperature, 0)::numeric AS min_temperature,
    tmins.min_temperature_system_id,

    COALESCE(tagg.max_temperature, 0)::numeric AS max_temperature,
    tmaxs.max_temperature_system_id,

    COALESCE(tavg.avg_temperature, 0)::numeric AS avg_temperature,
	ts.total_strings,
	os.online_strings,
	ac.active_strings,
	cd.cycle_count,
	cd.avg_efficiency


	

FROM (SELECT 1) base
LEFT JOIN customer_count      cc   ON true
LEFT JOIN system_count        sc   ON true
LEFT JOIN nameplate_sum       ns   ON true
LEFT JOIN step_data           sd   ON true
LEFT JOIN step_data_chr       stpc ON true
LEFT JOIN avg_storedenergy    seer ON true
LEFT JOIN agg_soc_data        asd  ON true
LEFT JOIN soh_data            sohd ON true
LEFT JOIN temp_agg            tagg ON true
LEFT JOIN temp_min_system     tmins ON true
LEFT JOIN temp_max_system     tmaxs ON true
LEFT JOIN temp_avg_data       tavg ON true
LEFT JOIN total_strings   ts  ON true
LEFT JOIN online_strings  os  ON true
LEFT JOIN active_strings  ac  ON true
LEFT JOIN cycle_data cd ON true;

 END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_summary(timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/system/api__get_system_summary.sql
-- DROP FUNCTION api.get_system_summary(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_system_summary(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_child bigint, child_group_name text, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_events bigint, count_string_charging bigint, count_string_discharging bigint, system_status text, connection_status text, min_temperature numeric, min_temperature_string integer, max_temperature numeric, max_temperature_string integer, avg_temperature numeric, last_data_entry timestamp with time zone, count_string_online bigint, cycle_count bigint, avg_efficiency numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
WITH
-- =====================================================
-- System
-- =====================================================
system_strings AS (
    SELECT string_id
    FROM meta.vw_string
    WHERE system_id = in_system_id
),

string_count AS (
    SELECT COUNT(*)::bigint AS string_count FROM system_strings
),

group_count AS (
    SELECT COUNT(*)::bigint AS child_count, gt.group_name
    FROM meta.group_levels p
    JOIN meta.group_types gt ON gt.group_type_id = p.group_type_id
    WHERE p.level_num = 1
      AND p.system_id = in_system_id
      AND p.logical_delete_ind = false
    GROUP BY gt.group_name
),

nameplate_sum AS (
    SELECT SUM(nameplate_energy) AS total_nameplate_energy
    FROM meta.vw_system
    WHERE system_id = in_system_id
),

-- =====================================================
-- latest POWER per string
-- =====================================================
latest_power AS (
    SELECT
        ss.string_id,
        p.string_current_avg,
        p.string_power,
        p.bucket
    FROM system_strings ss
    JOIN LATERAL (
        SELECT string_current_avg, string_power, bucket
        FROM tsdata.string_power_minute p
        WHERE p.string_id = ss.string_id
          AND p.bucket >= now() - interval '30 minutes'
        ORDER BY p.bucket DESC
        LIMIT 1
    ) p ON true
),

string_power_stats AS (
    SELECT
        COUNT(*) FILTER (WHERE string_current_avg <> 0) AS string_active_count,
        COUNT(*) FILTER (WHERE string_current_avg = 0)  AS string_inactive_count,
        COUNT(*) FILTER (WHERE string_power < 0)         AS count_string_charging,
        COUNT(*) FILTER (WHERE string_power > 0)         AS count_string_discharging
    FROM latest_power
),

-- =====================================================
-- latest SOC per string
-- =====================================================
latest_soc AS (
    SELECT
        ss.string_id,
        s.soc_avg,
        s.soc_min,
        s.soc_max
    FROM system_strings ss
    JOIN LATERAL (
        SELECT soc_avg, soc_min, soc_max
        FROM tsdata.soc_data_minute_avg s
        WHERE s.string_id = ss.string_id
          AND s.bucket BETWEEN NOW() - INTERVAL '1 day' AND NOW()
        ORDER BY s.bucket DESC
        LIMIT 1
    ) s ON true
),

soc_agg AS (
    SELECT
        ROUND(AVG(s.soc_avg),2) AS avg_soc,
        ROUND(MIN(s.soc_min),2) AS min_soc,
        ROUND(MAX(s.soc_max),2) AS max_soc,
        ROUND(AVG((sys.nameplate_energy * s.soc_avg)/100),2) AS total_stored_energy
    FROM latest_soc s
    JOIN meta.vw_system sys ON sys.system_id = in_system_id
),

-- =====================================================
-- latest TEMPERATURE per string
-- =====================================================
latest_temp AS (
    SELECT
        ss.string_id,
        t.temp_avg,
        t.temp_min,
        t.temp_max,
        t.bucket
    FROM system_strings ss
    JOIN LATERAL (
        SELECT temp_avg, temp_min, temp_max, bucket
        FROM tsdata.temperature_data_minute t
        WHERE t.string_id = ss.string_id
          AND t.bucket >= now() - interval '1 day'
        ORDER BY t.bucket DESC
        LIMIT 1
    ) t ON true
),

temp_agg AS (
    SELECT
        MIN(temp_min)::numeric AS min_temperature,
        MAX(temp_max)::numeric AS max_temperature,
        ROUND(AVG(temp_avg),2) AS avg_temperature
    FROM latest_temp
),

temp_min_string AS (
    SELECT string_id FROM latest_temp ORDER BY temp_min, bucket DESC LIMIT 1
),

temp_max_string AS (
    SELECT string_id FROM latest_temp ORDER BY temp_max DESC, bucket DESC LIMIT 1
),

-- =====================================================
-- Step data
-- =====================================================
step_data AS (
    SELECT
        SUM(CASE WHEN step_type_id = 3 THEN energy_sum END) AS global_discharge_energy,
        SUM(CASE WHEN step_type_id = 2 THEN energy_sum END) AS global_charge_energy,
        ROUND(AVG(CASE WHEN step_type_id = 3 THEN avg_duration END),2) AS global_discharge_duration,
        SUM(ABS(avg_duration))::bigint AS total_duration,
        COUNT(*) FILTER (WHERE step_type_id = 3) AS total_cycles,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration < 4) AS c_lt_4,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration BETWEEN 4 AND 6) AS c_4_6,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration BETWEEN 6 AND 10) AS c_6_10,
        COUNT(*) FILTER (WHERE step_type_id = 3 AND avg_duration >= 10) AS c_gt_10
    FROM tsdata.step_hourly sd
    JOIN system_strings ss ON ss.string_id = sd.string_id
    WHERE sd.bucket BETWEEN in_start_date AND in_end_date
),

-- =====================================================
-- Events
-- =====================================================
event_counts AS (
    SELECT
        SUM((et.severity = 1)::int)::bigint AS fault_count,
        SUM((et.severity = 2)::int)::bigint AS warning_count
    FROM tsdata.event_data e
    JOIN meta.event_types et ON et.event_type_id = e.event_type_id
    JOIN system_strings ss ON ss.string_id = e.string_id
),

-- =====================================================
-- Last data timestamp
-- =====================================================
last_data_entry AS (
    SELECT MAX(bucket) AS last_entry
    FROM (
        SELECT bucket FROM latest_power
        UNION ALL
        SELECT bucket FROM latest_temp
    ) x
),
online_strings AS (
    SELECT COUNT(*)::bigint AS online_string_count
    FROM latest_power
    WHERE bucket >= NOW() - interval '15 minutes'
),
cycle_data AS (
    SELECT 
        COUNT(*)::bigint            AS cycle_count,
        ROUND(100.0 * AVG(sc.efficiency),2) AS avg_efficiency
    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date
)

-- =====================================================
-- SELECT
-- =====================================================
SELECT
    gc.child_count,
    gc.group_name,
    sc.string_count,
    sps.string_active_count,
    sps.string_inactive_count,
    ns.total_nameplate_energy,
    soc.total_stored_energy,
    soc.avg_soc,
    soc.min_soc,
    soc.max_soc,
    ROUND(stp.global_discharge_energy,2),
    ROUND(stp.global_charge_energy,2),
    ROUND(100.0 * stp.c_lt_4  / NULLIF(stp.total_cycles,0),2),
    ROUND(100.0 * stp.c_4_6   / NULLIF(stp.total_cycles,0),2),
    ROUND(100.0 * stp.c_6_10  / NULLIF(stp.total_cycles,0),2),
    ROUND(100.0 * stp.c_gt_10 / NULLIF(stp.total_cycles,0),2),
    stp.total_duration,
    stp.global_discharge_duration,
    ev.fault_count,
    ev.warning_count,
    COALESCE(ev.fault_count + ev.warning_count,0),
    CASE WHEN lde.last_entry < now() - interval '15 minutes' THEN 0 ELSE sps.count_string_charging END,
    CASE WHEN lde.last_entry < now() - interval '15 minutes' THEN 0 ELSE sps.count_string_discharging END,
    CASE
        WHEN lde.last_entry < now() - interval '15 minutes' THEN 'Unknown'
        WHEN sps.count_string_charging > sps.count_string_discharging THEN 'Charging'
        WHEN sps.count_string_charging < sps.count_string_discharging THEN 'Discharging'
        ELSE 'Resting'
    END,
    CASE
        WHEN lde.last_entry > now() - interval '15 minutes' THEN 'Online'
        ELSE 'Offline'
    END,
    ta.min_temperature,
    tmin.string_id,
    ta.max_temperature,
    tmax.string_id,
    ta.avg_temperature,
    lde.last_entry,
  os.online_string_count,
    cd.cycle_count,
    cd.avg_efficiency
FROM (SELECT 1) base
LEFT JOIN group_count gc ON true
LEFT JOIN string_count sc ON true
LEFT JOIN nameplate_sum ns ON true
LEFT JOIN soc_agg soc ON true
LEFT JOIN string_power_stats sps ON true
LEFT JOIN step_data stp ON true
LEFT JOIN event_counts ev ON true
LEFT JOIN temp_agg ta ON true
LEFT JOIN temp_min_string tmin ON true
LEFT JOIN temp_max_string tmax ON true
LEFT JOIN last_data_entry lde ON true
LEFT JOIN online_strings os ON true
LEFT JOIN cycle_data cd ON true;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_summary(int4, timestamptz, timestamptz) TO customer_role;
