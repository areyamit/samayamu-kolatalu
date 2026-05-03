-- DROP FUNCTION api.get_realtime_fleet_discharge_power(timestamptz, bpchar);
-- Note: DROP commented out - first deployment of new function

CREATE OR REPLACE FUNCTION api.get_realtime_fleet_discharge_power(in_start_date timestamp with time zone, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, discharge_power numeric)
 LANGUAGE plpgsql
AS $function$
DECLARE
    -- End timestamp is always the current system time
    in_end_date timestamp with time zone := now();
BEGIN
    
    -- Real-Time Global Discharge Power Trend
    RETURN QUERY
    SELECT 
        -- 1. Using time_bucket_gapfill to ensure continuous 1-minute data points for UI
        -- sp.bucket refers to the table column specifically to avoid ambiguity
        time_bucket_gapfill('1 minute', sp.bucket, tz, in_start_date, in_end_date) AS bucket,
        
        -- 2. Logic: Sum only positive power values (Discharging strings)
        -- COALESCE handles missing data by returning 0 instead of NULL
        COALESCE(SUM(sp.string_power), 0)::numeric AS discharge_power
        
    FROM 
        tsdata.string_power_minute sp -- Minute-level pre-aggregated power data
    -- 3. Security Layer: Join with vw_string which filters data by CURRENT_USER
    -- This ensures a user only sees data they are authorized to access (RBAC)
    INNER JOIN meta.vw_string s ON sp.string_id = s.string_id 
    WHERE 
        -- 4. Filters: Date range and Discharge logic (>0)
        sp.bucket BETWEEN in_start_date AND in_end_date
        AND sp.string_power > 0
        
    GROUP BY 
        1 -- Uses positional reference for the first column (bucket) to avoid ambiguity
    ORDER BY 
        1 DESC; -- Ordered by the latest minute first
        
END;
$function$
;


GRANT ALL ON FUNCTION api.get_realtime_fleet_discharge_power(timestamptz, bpchar) TO customer_role;
