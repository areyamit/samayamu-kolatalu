-- GENERATED from release/V63.txt. Do not edit it manually.

-- >>> api_endpoints/group/api__get_group_power_voltage_current_trend.sql
-- DROP FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_power_voltage_current_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, calc_voltage numeric, sum_current numeric, sum_power numeric)
 LANGUAGE plpgsql
AS $function$ 
BEGIN
	
	IF in_time_bucket = 'minute' then
		-- Check if the time bucket parameter is set to 'minute'
		-- Return aggregated minute soc data
	    RETURN QUERY
		WITH valid_strings AS (
	    SELECT DISTINCT v.string_id
	    FROM meta.vw_string v
	    WHERE v.system_id = in_system_id
	      AND v.group_id IN (
	          SELECT leaf_group_id
	          FROM api.get_group_details(in_group_id, in_system_id)
	      )
		),
		per_string AS (
		    SELECT
		        time_bucket_gapfill('5 minutes', sp.bucket, tz) AS bucket,
		        sp.string_id,
		        AVG(sp.string_current_avg) AS avg_current,
		        SUM(sp.string_power) AS sum_power
		    FROM tsdata.string_power_minute sp
		    JOIN valid_strings vs ON vs.string_id = sp.string_id
		    WHERE sp.bucket >= in_start_date
		      AND sp.bucket < in_end_date
		    GROUP BY time_bucket_gapfill('5 minutes', sp.bucket, tz), sp.string_id
		)
		SELECT
		    per_string.bucket,
		    CASE
		        WHEN SUM(per_string.avg_current) = 0 THEN 0
		        ELSE ABS(ROUND(SUM(per_string.sum_power) / SUM(per_string.avg_current), 2))
		    END AS calc_voltage,
		    ROUND(SUM(per_string.avg_current), 2) AS sum_current,
		    ROUND(SUM(per_string.sum_power)/1000, 2) AS sum_power
		FROM per_string
		GROUP BY per_string.bucket
		ORDER BY per_string.bucket;

	
	ELSIF in_time_bucket = 'hourly' then
		-- Check if the time bucket parameter is set to 'hourly'
		-- Return aggregated hourly soc data
	    RETURN QUERY
		WITH valid_strings AS (
        SELECT DISTINCT v.string_id
        FROM meta.vw_string v
        WHERE v.system_id = in_system_id
          AND v.group_id IN (
              SELECT leaf_group_id
              FROM api.get_group_details(in_group_id, in_system_id)
          )
	    ),
	    per_string AS (
	        SELECT
	            time_bucket_gapfill('1 hour', sp.bucket, tz) AS bucket,
	            sp.string_id,
	            AVG(sp.string_current_avg) AS avg_current,
	            SUM(sp.string_power) AS sum_power
	        FROM tsdata.string_power_hourly sp
	        JOIN valid_strings vs ON vs.string_id = sp.string_id
	        WHERE sp.bucket >= in_start_date
	          AND sp.bucket < in_end_date
	        GROUP BY time_bucket_gapfill('1 hour', sp.bucket, tz), sp.string_id
	    )
	    SELECT
	        per_string.bucket,
	        CASE
	            WHEN SUM(per_string.avg_current) = 0 THEN 0
	            ELSE ABS(ROUND(SUM(per_string.sum_power) / SUM(per_string.avg_current), 2))
	        END AS calc_voltage,
	        ROUND(SUM(per_string.avg_current), 2) AS sum_current,
	        ROUND(SUM(per_string.sum_power)/1000, 2) AS sum_power
	    FROM per_string
	    GROUP BY per_string.bucket
	    ORDER BY per_string.bucket;
     ELSE
		-- Default case: return aggregated daily soc data
    	-- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		WITH valid_strings AS (
        SELECT DISTINCT v.string_id
        FROM meta.vw_string v
        WHERE v.system_id = in_system_id
          AND v.group_id IN (
              SELECT leaf_group_id
              FROM api.get_group_details(in_group_id, in_system_id)
          )
	    ),
	    per_string AS (
	        SELECT
	            time_bucket_gapfill('1 day', sp.bucket, tz) AS bucket,
	            sp.string_id,
	            AVG(sp.string_current_avg) AS avg_current,
	            SUM(sp.string_power) AS sum_power
	        FROM tsdata.string_power_hourly sp
	        JOIN valid_strings vs ON vs.string_id = sp.string_id
	        WHERE sp.bucket >= in_start_date
	          AND sp.bucket < in_end_date
	        GROUP BY time_bucket_gapfill('1 day', sp.bucket, tz), sp.string_id
	    )
	    SELECT
	        per_string.bucket,
	        CASE
	            WHEN SUM(per_string.avg_current) = 0 THEN 0
	            ELSE ABS(ROUND(SUM(per_string.sum_power) / SUM(per_string.avg_current), 2))
	        END AS calc_voltage,
	        ROUND(SUM(per_string.avg_current), 2) AS sum_current,
	        ROUND(SUM(per_string.sum_power)/1000, 2) AS sum_power
	    FROM per_string
	    GROUP BY per_string.bucket
	    ORDER BY per_string.bucket;
	END IF;
            
END;
$function$
;

GRANT ALL ON FUNCTION api.get_group_power_voltage_current_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
