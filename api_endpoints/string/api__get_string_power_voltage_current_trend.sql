drop function if exists api.get_string_power_voltage_current_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_string_power_voltage_current_trend(in_string_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, sum_power numeric, calc_voltage numeric, sum_current numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    if in_time_bucket = 'minute' then
    	RETURN QUERY
        WITH params AS (
            SELECT 
                in_string_id::INT as string_id,
                in_start_date::timestamp AS start_date,  -- 🧩 start date
                in_end_date::timestamp AS end_date     -- 🧩 end date
        )
        SELECT 
            sph.bucket, 
            round(sph.string_power/1000,2) AS sum_power,  
            case 
                when cast(sph.string_current_avg as real) = 0.0 then 0.0
                else abs(round((sph.string_power / sph.string_current_avg),2))
            end as calc_voltage,
            round(sph.string_current_avg,2) AS sum_current
        from
            params p
        join tsdata.string_power_minute sph on sph.string_id = p.string_id  -- Get hourly power data from Materialized view
        JOIN meta.vw_string st ON st.string_id = sph.string_id    -- Join with string view and filter on stringid
        WHERE
            sph.bucket >= p.start_date AND sph.bucket < p.end_date; --filter by date range
            
    elseif in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
    	RETURN QUERY
        WITH params AS (
            SELECT 
                in_string_id::INT as string_id,
                in_start_date::timestamp AS start_date,  -- 🧩 start date
                in_end_date::timestamp AS end_date     -- 🧩 end date
        )
        SELECT 
            sph.bucket, 
            round(sph.string_power/1000,2) AS sum_power,  
            case 
                when cast(sph.string_current_avg as real) = 0.0 then 0.0
                else abs(round((sph.string_power / sph.string_current_avg),2))
            end as calc_voltage,
            round(sph.string_current_avg,2) AS sum_current
        from
            params p
        join tsdata.string_power_hourly sph on sph.string_id = p.string_id  -- Get hourly power data from Materialized view
        JOIN meta.vw_string st ON st.string_id = sph.string_id    -- Join with string view and filter on stringid
        WHERE
            sph.bucket >= p.start_date AND sph.bucket < p.end_date; --filter by date range

	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
    	RETURN QUERY
        WITH params AS (
            SELECT 
                in_string_id::INT as string_id,
                in_start_date::timestamp AS start_date,  -- 🧩 start date
                in_end_date::timestamp AS end_date     -- 🧩 end date
        )
        SELECT 
            sph.bucket, 
            round(sph.string_power/1000,2) AS sum_power,  
            case 
                when cast(sph.string_current_avg as real) = 0.0 then 0.0
                else abs(round((sph.string_power / sph.string_current_avg),2))
            end as calc_voltage,
            round(sph.string_current_avg,2) AS sum_current
        from
            params p
        join tsdata.string_power_daily sph on sph.string_id = p.string_id  -- Get hourly power data from Materialized view
        JOIN meta.vw_string st ON st.string_id = sph.string_id    -- Join with string view and filter on stringid
        WHERE
            sph.bucket >= p.start_date AND sph.bucket < p.end_date; --filter by date range
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_power_voltage_current_trend(int4, date, date, varchar) TO customer_role;
