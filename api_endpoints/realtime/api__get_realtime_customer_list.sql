-- DROP FUNCTION api.get_realtime_customer_list(int4, int4);
-- Note: DROP commented out - first deployment of new function

CREATE OR REPLACE FUNCTION api.get_realtime_customer_list(in_limit integer, in_offset integer)
 RETURNS TABLE(system_id integer, system_name text, status text, current_power_kw numeric, energy_today_kwh numeric, alerts_count bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    -- Step 1: Identify "Active" strings that sent data in the last 15 minutes
    WITH active_strings AS (
        SELECT DISTINCT ON (spm.string_id) 
               spm.string_id, 
               spm.string_power,
               s.system_id
        FROM tsdata.string_power_minute spm -- Real-time power table
        JOIN meta.vw_string s ON spm.string_id = s.string_id -- Link strings to systems
        WHERE spm.bucket >= (NOW() - INTERVAL '15 minutes') -- "Active" definition
        ORDER BY spm.string_id, spm.bucket DESC -- Get the latest reading for each string
    ),
    
    -- Step 2: Aggregate string data to System Level
    system_metrics AS (
        SELECT 
            ast.system_id,
            ROUND(SUM(ast.string_power) / 1000.0, 2) AS total_power_kw, -- Convert W to kW
            CASE 
                WHEN SUM(ast.string_power) > 0 THEN 'Discharging'
                WHEN SUM(ast.string_power) < 0 THEN 'Charging'
                ELSE 'Resting'
            END AS system_status
        FROM active_strings ast
        GROUP BY ast.system_id
    ),
    
    -- Step 3: Get Energy Discharged Today (step_type_id = 3)
    energy_today AS (
        SELECT 
            vs.system_id,
            ROUND(SUM(sd.energy_sum), 2) AS total_energy_today
        FROM meta.vw_string vs
        JOIN tsdata.step_daily sd ON vs.string_id = sd.string_id -- Daily summary
        WHERE sd.bucket = CURRENT_DATE -- Filter for today's date
          AND sd.step_type_id = 3 -- 3 is for Discharge energy
        GROUP BY vs.system_id
    )

    -- Final Step: Combine everything with System Metadata
    SELECT 
        vs.system_id,
        vs.system_name,
        COALESCE(sm.system_status, 'Resting') AS status,
        COALESCE(sm.total_power_kw, 0) AS current_power_kw,
        COALESCE(et.total_energy_today, 0) AS energy_today_kwh,
        0::bigint AS alerts_count -- Hardcoded as 0 as per requirement
    FROM meta.vw_system vs -- System metadata view
    JOIN system_metrics sm ON vs.system_id = sm.system_id -- Only show systems that are active
    LEFT JOIN energy_today et ON vs.system_id = et.system_id
    ORDER BY vs.system_name
    LIMIT in_limit OFFSET in_offset; -- Pagination logic
END;
$function$
;


GRANT ALL ON FUNCTION api.get_realtime_customer_list(int4, int4) TO customer_role;
