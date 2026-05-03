DROP FUNCTION IF EXISTS api.get_string_voltage_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_voltage_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, sum_voltage numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('5 minutes', sph.bucket,tz),ROUND(AVG(sph.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_minute sph  -- Get minute power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes', sph.bucket,tz);  -- Group results by time bucket


	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	    RETURN QUERY
	        SELECT time_bucket_gapfill('1 hour', sph.bucket,tz),ROUND(AVG(sph.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_hourly sph  -- Get hourly power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = sph.string_id and st.string_id = in_string_id   -- Join with string view and filter on stringid
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour', sph.bucket,tz);  -- Group results by time bucket
	ELSE
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
	         SELECT time_bucket_gapfill('1 day', spd.bucket,tz),ROUND(AVG(spd.string_voltage_sum),2) AS string_voltage_sum
	        FROM tsdata.string_power_daily spd  -- Get daily power data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = spd.string_id and st.string_id = in_string_id -- Join with string view and filter on stringid
			WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day', spd.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;



GRANT ALL ON FUNCTION api.get_string_voltage_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
