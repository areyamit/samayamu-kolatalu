-- DROP FUNCTION api.get_string_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_string_discharge_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sum_discharge_energy numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute  step dischage energy data
		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_minute sd   -- Get minute step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz)  ;  -- Group results by time bucket


ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly  step dischage energy data
		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_hourly sd   -- Get hourly step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND str.string_id = in_string_id  --filter on input string id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz)  ;  -- Group results by time bucket

ELSE
		-- Default case: return aggregated daily step dischage energy data
    	-- (Triggers for any value other than 'hourly')
 		RETURN QUERY
		--Calculate sum of discharge energy when the  step type is discharge
        SELECT
             time_bucket_gapfill('1 day', sd.bucket,tz), round(SUM(energy_sum),1) AS sum_discharge_energy
        FROM
            tsdata.step_daily sd   -- Get daily step duration data from Materialized view
        JOIN meta.vw_string str ON sd.string_id = str.string_id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id  = 3 AND
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND str.string_id = in_string_id   --filter on input string id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz)  ; -- Group results by time bucket
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
