-- DROP FUNCTION api.get_customer_detailed_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_detailed_discharge_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, system_id integer, system_name text, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

	IF in_time_bucket = 'minute' then
	-- Return minute aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT 
            time_bucket_gapfill('5 minutes', c.start_time, tz),
            sys.system_id,
            sys.system_name,
            SUM(c.total_discharge_duration)::numeric AS total_energy_discharged
        FROM tsdata.system_cycle c
		JOIN meta.vw_system sys ON sys.system_id = c.system_id
        WHERE c.start_time BETWEEN in_start_date AND in_end_date
          AND sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('5 minutes', c.start_time,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('5 minutes', c.start_time,tz),sys.system_id,sys.system_name;
		
	ELSIF in_time_bucket = 'hourly' then
	-- Return hourly aggregated step discharge data for the all systems of a customer
 		RETURN QUERY
        SELECT 
            time_bucket_gapfill('1 hour', c.start_time, tz),
            sys.system_id,
            sys.system_name,
            SUM(c.total_discharge_duration)::numeric AS total_energy_discharged
        FROM tsdata.system_cycle c
        JOIN meta.vw_system sys ON sys.system_id = c.system_id
        WHERE c.start_time BETWEEN in_start_date AND in_end_date
          AND sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 hour', c.start_time,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 hour', c.start_time,tz),sys.system_id,sys.system_name;
ELSE
	-- Return daily aggregated step discharge data for the all systems of a customer
 	RETURN QUERY
	SELECT 
            time_bucket_gapfill('1 day', c.start_time, tz),
            sys.system_id,
            sys.system_name,
            SUM(c.total_discharge_duration)::numeric AS total_energy_discharged
        FROM tsdata.system_cycle c
        JOIN meta.vw_system sys ON sys.system_id = c.system_id
        WHERE c.start_time BETWEEN in_start_date AND in_end_date
          AND sys.customer_id = in_customer_id
            
        GROUP BY time_bucket_gapfill('1 day', c.start_time,tz),sys.system_id,sys.system_name  -- Group by time window and system attributes
		ORDER BY time_bucket_gapfill('1 day', c.start_time,tz),sys.system_id,sys.system_name;
      END IF;      
            END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_detailed_discharge_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
