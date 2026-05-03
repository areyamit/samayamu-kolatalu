drop function if exists api.get_customer_power_voltage_current_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_power_voltage_current_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, calc_voltage numeric, sum_current numeric, sum_power numeric)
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
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('5 minutes', sp.bucket,tz) bucket,
			case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round((sum(sp.string_power) / sum(sp.string_current_avg)),2))
			end as calc_voltage,
			ROUND(sum(sp.string_current_avg)/1000,2) AS sum_current,
			ROUND(sum(sp.string_power),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_5minute sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('5 minutes', sp.bucket,tz);

    ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage duration data
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 hour', sp.bucket,tz) bucket, 
			abs(case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round((sum(sp.string_power) / sum(sp.string_current_avg)),2))
			end) as calc_voltage,
			ROUND(sum(sp.string_current_avg)/1000,2) AS sum_current,
			ROUND(sum(sp.string_power),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_hourly sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 hour', sp.bucket,tz);

	ELSE
		-- Default case: return aggregated daily step dischage duration data
    	-- (Triggers for any value other than 'hourly')
		RETURN QUERY
		WITH params AS (
			SELECT 
				in_customer_id::INT AS customer_id,             -- 🧩 system ID
				in_start_date::timestamptz AS start_date,  -- 🧩 start date
				in_end_date::timestamptz AS end_date     -- 🧩 end date
		)
		SELECT
			time_bucket_gapfill('1 day', sp.bucket,tz) bucket, 
			abs(case
				when cast(sum(sp.string_current_avg) as real) = 0.0 then 0.0
				else abs(round((sum(sp.string_power) / sum(sp.string_current_avg)),2))
			end) as calc_voltage,
			ROUND(sum(sp.string_current_avg)/1000,2) AS sum_current,
			ROUND(sum(sp.string_power),2) AS sum_power
		from
			params p
		join meta.vw_system s on s.customer_id = p.customer_id
		join meta.vw_string st on st.system_id = s.system_id
		join tsdata.string_power_daily sp on sp.string_id = st.string_id 
		where 
			sp.bucket >= p.start_date and sp.bucket < p.end_date 
		group by time_bucket_gapfill('1 day', sp.bucket,tz);
	END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_power_voltage_current_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
