-- DROP FUNCTION api.get_realtime_summary();
-- Note: DROP commented out - first deployment of new function

CREATE OR REPLACE FUNCTION api.get_realtime_summary()
 RETURNS TABLE(total_systems bigint, total_strings bigint, active_systems bigint, active_strings bigint, discharged_energy_today numeric, discharged_energy_yesterday numeric, discharged_energy_7day_avg numeric, total_stored_energy numeric, fleet_avg_soc numeric, cycles_today bigint)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    WITH 
    -- ------------------------------------------------------------------
    -- 1. INVENTORY
    -- We use 'meta.vw_system' and 'meta.vw_string' to apply RLS.
    -- ------------------------------------------------------------------
    inventory_counts AS (
        SELECT 
            (SELECT count(*) FROM meta.vw_system)::BIGINT as sys_count,
            (SELECT count(*) FROM meta.vw_string)::BIGINT as str_count
    ),

    -- ------------------------------------------------------------------
    -- 2. ACTIVE STATUS (Source: Materialized View 'soc_data_minute_avg')
    -- Logic: Heartbeat check (Data received in last 15 mins).
    -- ------------------------------------------------------------------
    active_data AS (
        SELECT DISTINCT s.string_id, s.system_id 
        FROM tsdata.soc_data_minute_avg d
        JOIN meta.vw_string s ON d.string_id = s.string_id
        WHERE d.bucket >= NOW() - INTERVAL '15 minutes'
    ),
    active_aggregates AS (
        SELECT 
            count(DISTINCT system_id)::BIGINT as active_sys_count,
            count(DISTINCT string_id)::BIGINT as active_str_count
        FROM active_data
    ),

    -- ------------------------------------------------------------------
    -- 3. ENERGY STATS (Source: tsdata.system_cycle)
    -- Logic: Aggregating energy_discharged based on start_time.
    -- ------------------------------------------------------------------
    energy_calc AS (
        SELECT
            COALESCE(SUM(CASE WHEN c.start_time >= CURRENT_DATE THEN c.energy_discharged ELSE 0 END), 0)::NUMERIC as energy_today,
            COALESCE(SUM(CASE WHEN c.start_time >= CURRENT_DATE - 1 AND c.start_time < CURRENT_DATE THEN c.energy_discharged ELSE 0 END), 0)::NUMERIC as energy_yesterday,
            COALESCE(SUM(CASE WHEN c.start_time >= CURRENT_DATE - 8 AND c.start_time < CURRENT_DATE - 1 THEN c.energy_discharged END) / 7.0, 0)::NUMERIC as energy_7day_avg
        FROM tsdata.system_cycle c
        JOIN meta.vw_system s ON c.system_id = s.system_id
        WHERE c.start_time >= CURRENT_DATE - 8
    ),

    -- ------------------------------------------------------------------
    -- 4. FLEET SOC (Source: Weighted Avg using MV)
    -- Logic: (Sum of (SoC * Capacity)) / Total Capacity.
    -- ------------------------------------------------------------------
    latest_string_soc AS (
        SELECT DISTINCT ON (d.string_id)
            d.string_id,
            s.system_id,
            d.soc_avg as avg_soc
        FROM tsdata.soc_data_minute_avg d
        JOIN meta.vw_string s ON d.string_id = s.string_id
        WHERE d.bucket >= NOW() - INTERVAL '24 hours' -- Lookback window to catch latest
        ORDER BY d.string_id, d.bucket DESC
    ),
    system_level_storage AS (
        SELECT 
            lss.system_id,
            AVG(lss.avg_soc) as sys_avg_soc,
            sys.nameplate_energy
        FROM latest_string_soc lss
        JOIN meta.vw_system sys ON lss.system_id = sys.system_id
        GROUP BY lss.system_id, sys.nameplate_energy
    ),
    fleet_stats AS (
        SELECT
            SUM((sys_avg_soc / 100.0) * nameplate_energy)::NUMERIC as total_stored,
            SUM(nameplate_energy)::NUMERIC as total_cap
        FROM system_level_storage
    ),

    -- ------------------------------------------------------------------
    -- 5. CYCLE COUNTS (Source: System Cycle)
    -- ------------------------------------------------------------------
    cycle_calc AS (
        SELECT count(*)::BIGINT as cycle_count_today
        FROM tsdata.system_cycle c
        JOIN meta.vw_system s ON c.system_id = s.system_id
        WHERE c.start_time >= CURRENT_DATE
    )

    -- ------------------------------------------------------------------
    -- FINAL OUTPUT
    -- ------------------------------------------------------------------
    SELECT
        i.sys_count,
        i.str_count,
        a.active_sys_count,
        a.active_str_count,
        e.energy_today,
        e.energy_yesterday,
        ROUND(e.energy_7day_avg, 2),
        ROUND(f.total_stored, 2),
        CASE WHEN f.total_cap > 0 
             THEN ROUND((f.total_stored / f.total_cap) * 100, 2)
             ELSE 0 
        END::NUMERIC as fleet_soc,
        c.cycle_count_today
    FROM inventory_counts i
    CROSS JOIN active_aggregates a
    CROSS JOIN energy_calc e
    CROSS JOIN fleet_stats f
    CROSS JOIN cycle_calc c;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_realtime_summary() TO customer_role;
