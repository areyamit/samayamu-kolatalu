DROP FUNCTION IF EXISTS api.get_pbu_power_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_pbu_power_trend(in_string_id integer, in_pbu_position integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_power numeric, min_power numeric, max_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute voltage data
	        SELECT time_bucket_gapfill('5 minutes',vdd.bucket,tz),
 			ROUND((AVG(vdd.voltage_avg[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdd.voltage_min[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdd.voltage_max[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_minute_pbu vdd   -- Get minute voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('5 minutes',vdd.bucket,tz);  -- Group results by time bucket

	ELSIF in_time_bucket = 'hourly' then
	    RETURN QUERY
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly voltage data
	        SELECT time_bucket_gapfill('1 hour',vdd.bucket,tz),
 			ROUND((AVG(vdd.voltage_avg[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdd.voltage_min[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdd.voltage_max[in_pbu_position]*vdd.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_hourly_pbu vdd   -- Get hourly voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdd.string_id and st.string_id = in_string_id
	        WHERE
	            vdd.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 hour',vdd.bucket,tz);  -- Group results by time bucket

	ELSE
	    RETURN QUERY
	-- Default case: return aggregated daily voltage data
    -- (Triggers for any value other than 'hourly')
	        SELECT time_bucket_gapfill('1 day',vdh.bucket,tz),
 			ROUND((AVG(vdh.voltage_avg[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_avg,
 			ROUND((MIN(vdh.voltage_min[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_min,
 			ROUND((MIN(vdh.voltage_max[in_pbu_position]*vdh.string_current_avg)/1000),1) AS power_max
	        FROM tsdata.voltage_data_hourly_pbu vdh    -- Get daily voltage data from Materialized view
			JOIN meta.vw_string  st ON st.string_id = vdh.string_id and st.string_id = in_string_id
	        WHERE
	            vdh.bucket BETWEEN  in_start_date AND in_end_date  --filter by date range

	        GROUP BY time_bucket_gapfill('1 day',vdh.bucket,tz);  -- Group results by time bucket
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_pbu_power_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
