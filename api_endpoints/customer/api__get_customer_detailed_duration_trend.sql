DROP FUNCTION IF EXISTS api.get_customer_detailed_duration_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_duration_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	-- Return minute aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_minute sd  -- Get minute step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date  -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('5 minutes', sd.bucket,tz),sys.system_id,sys.system_name;
		 
    ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	-- Return hourly aggregated step discharge data for the all systems of a customer
		RETURN QUERY
        SELECT
             time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name, Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_hourly sd  -- Get hourly step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id  -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND 
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND sys.customer_id= in_customer_id
         GROUP BY time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 hour', sd.bucket,tz),sys.system_id,sys.system_name;
ELSE
	-- (Triggers for any value other than 'hourly')
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
            SELECT
             time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name,  Round(AVG(avg_duration),1) AS avg_discharge_duration
        FROM
            tsdata.step_daily sd  -- Get daily step discharge data from Materialized view
        JOIN meta.vw_string  st ON st.string_id = sd.string_id  -- Join String view to MV on string Id
		JOIN meta.vw_system sys ON st.system_id = sys.system_id AND sys.customer_id = in_customer_id -- Join to system view and filter on desired customer id
		--JOIN meta.step_types stp ON sd.step_type_id = stp.step_type_id
        WHERE sd.step_type_id=3   AND  
            sd.bucket BETWEEN  in_start_date AND in_end_date   -- Filter by date range
			AND sys.customer_id = in_customer_id
         GROUP BY time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		 ORDER BY time_bucket_gapfill('1 day', sd.bucket,tz),sys.system_id,sys.system_name;
END IF;
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_detailed_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
