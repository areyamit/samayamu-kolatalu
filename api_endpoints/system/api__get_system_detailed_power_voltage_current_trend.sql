DROP FUNCTION IF EXISTS api.get_system_detailed_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_power_voltage_current_trend(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_id integer, parent_name text, sum_power numeric, sum_current numeric, calc_voltage numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated soc data for the all systems of a customer
		RETURN QUERY 

		with strings_for_level as (
		select
			gd.l1_group_id group_id, 
			gd.l1_group_name group_name, 
			gd.l1_group_instance group_instance_label, 
			gd.leaf_group_id parent_id,
			st.string_id string_id,
			gd.system_id system_id
		from api.get_group_hierarchy(0, in_system_id) AS gd
		join meta.vw_string st on st.group_id = gd.leaf_group_id)
		--select * from strings
		SELECT 
			time_bucket_gapfill('5 minutes', sp.bucket,tz) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_5minute sp on s.string_id = sp.string_id
		where 
			sp.bucket BETWEEN in_start_date AND in_end_date  -- Filter by date range
		GROUP BY time_bucket_gapfill('5 minutes', sp.bucket,tz), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
		
	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated soc data for the all systems of a customer
		RETURN QUERY 
		with strings_for_level as (
		select
			gd.l1_group_id group_id, 
			gd.l1_group_name group_name, 
			gd.l1_group_instance group_instance_label, 
			gd.leaf_group_id parent_id,
			st.string_id string_id,
			gd.system_id system_id
		from api.get_group_hierarchy(0, in_system_id) AS gd
		join meta.vw_string st on st.group_id = gd.leaf_group_id)
		--select * from strings
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket,tz) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_hourly sp on s.string_id = sp.string_id
		where sp.bucket BETWEEN in_start_date AND in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket,tz), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
	
	
 
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated soc data for the all systems of a customer
	ELSE 
    	RETURN QUERY

		with strings_for_level as (
		select
			gd.l1_group_id group_id, 
			gd.l1_group_name group_name, 
			gd.l1_group_instance group_instance_label, 
			gd.leaf_group_id parent_id,
			st.string_id string_id,
			gd.system_id system_id
		from api.get_group_hierarchy(0, in_system_id) AS gd
		join meta.vw_string st on st.group_id = gd.leaf_group_id)
		--select * from strings
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket,tz) bucket,
			s.group_id,
			(rtrim(s.group_name,'s') || ' ' || lpad(s.group_instance_label::text, 2, '0')) AS parent_name,
			round(sum(sp.string_power)/1000,2) as sum_power,
			round(sum(sp.string_current_avg),2) as sum_current,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round(sum(sp.string_power) / sum(sp.string_current_avg),2))
			end as calc_voltage
		FROM strings_for_level s
		join tsdata.string_power_hourly sp on s.string_id = sp.string_id
		where sp.bucket BETWEEN in_start_date AND in_end_date    -- Filter by date range
		GROUP BY time_bucket_gapfill('1 day', sp.bucket,tz), s.group_id, s.group_name, s.group_instance_label;  -- Group by time window and system attributes
	
	
	END IF;
            
END;
$function$
;



grant all on function api.get_system_detailed_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) to customer_role;