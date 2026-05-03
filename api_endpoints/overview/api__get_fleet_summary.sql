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
			step_data AS (

			    WITH system_string_count AS (
			        SELECT
			            system_id,
			            COUNT(*)::numeric AS string_count
			        FROM meta.vw_string
			        GROUP BY system_id
			    )
			
			    SELECT
			        COALESCE(SUM(sc.energy_discharged),0)::numeric AS global_discharge_energy,
			
			        ROUND(
			            AVG(sc.total_discharge_duration / NULLIF(sc.string_count,0)),
			        2)::numeric AS global_discharge_duration,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 4
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_less_than_4,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 4
			                     AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 6
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_between_4_and_6,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 6
			                     AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 10
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_between_6_and_10,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 10
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_greater_than_10
			
			    FROM tsdata.system_cycle sc
			    JOIN system_string_count ssc
			         ON sc.system_id = ssc.system_id
			
			    WHERE sc.completed = TRUE
			      AND sc.start_time BETWEEN in_start_date AND in_end_date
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