CREATE OR REPLACE FUNCTION api.get_customer_vcp_trend(
	in_customer_id integer, 
	in_start_date timestamp without time zone,
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric, sum_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 minute', sp.bucket) bucket, 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 minute', sp.bucket);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket) bucket, 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 hour', sp.bucket);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket) bucket, 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_daily sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 day', sp.bucket);
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_vcp_trend(int4, timestamp, timestamp, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_system_vcp_trend(
	in_system_id integer, 
	in_start_date timestamp without time zone,
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric, sum_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 minute', sp.bucket) bucket, 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 minute', sp.bucket);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket) bucket, 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 hour', sp.bucket);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket) bucket, 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from
			params p
		join meta.vw_string st on st.system_id = p.system_id
		join tsdata.string_power_daily sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 day', sp.bucket);
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_vcp_trend(int4, timestamp, timestamp, varchar) TO customer_role;


CREATE OR REPLACE FUNCTION api.get_group_vcp_trend(
	in_group_id integer, 
	in_system_id integer, 
	in_start_date timestamp without time zone, 
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric, sum_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 minute', sp.bucket), 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from params p
		join meta.vw_string v on v.system_id = p.system_id
		Join api.get_group_details(p.group_id, p.system_id) gh on v.group_id = gh.leaf_group_id
		join tsdata.string_power_minute sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('1 minute', sp.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 minute', sp.bucket);
	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 hour', sp.bucket), 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from params p
		join meta.vw_string v on v.system_id = p.system_id
		Join api.get_group_details(p.group_id, p.system_id) gh on v.group_id = gh.leaf_group_id
		join tsdata.string_power_hourly sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('1 hour', sp.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 hour', sp.bucket);
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		WITH params AS (
			SELECT 
				in_group_id::INT as group_id,
				in_system_id::INT AS system_id,             -- 🧩 system ID
				in_start_date::timestamp AS start_date,  -- 🧩 start date
				in_end_date::timestamp AS end_date     -- 🧩 end date
		)
		SELECT 
			time_bucket_gapfill('1 day', sp.bucket), 
			ROUND((sum(sp.string_voltage_sum)),2) AS sum_voltage,
			ROUND((sum(sp.string_current_avg)),2) AS sum_current,
			ROUND((sum(sp.string_power)),2) AS sum_power
		from params p
		join meta.vw_string v on v.system_id = p.system_id
		Join api.get_group_details(p.group_id, p.system_id) gh on v.group_id = gh.leaf_group_id
		join tsdata.string_power_daily sp on sp.string_id = v.string_id
		WHERE
			sp.bucket >=  p.start_date AND sp.bucket < p.end_date
		GROUP BY time_bucket_gapfill('1 day', sp.bucket)  -- Group results by time bucket
		ORDER BY time_bucket_gapfill('1 day', sp.bucket);
	END IF;
            
END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_vcp_trend(int4, int4, timestamp, timestamp, varchar) TO customer_role;
