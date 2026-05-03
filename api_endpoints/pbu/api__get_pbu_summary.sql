-- DROP FUNCTION api.get_pbu_summary(int4, int4, date, date);

CREATE OR REPLACE FUNCTION api.get_pbu_summary(in_string_id integer, in_pbu_position integer, in_start_date date, in_end_date date)
 RETURNS TABLE(pbu_power numeric, count_active_pbu bigint, count_offline_pbu bigint, avg_soc numeric, min_soc numeric, max_soc numeric, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN   
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;
 	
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
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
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
						where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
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


GRANT ALL ON FUNCTION api.get_pbu_summary(int4,int4, date, date) TO customer_role;