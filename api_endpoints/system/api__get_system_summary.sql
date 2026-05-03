-- DROP FUNCTION api.get_system_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_summary(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_child bigint, child_group_name text, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_events bigint, count_string_charging bigint, count_string_discharging bigint, system_status text, connection_status text, min_temperature numeric, min_temperature_string integer, max_temperature numeric, max_temperature_string integer, avg_temperature numeric, last_data_entry timestamp with time zone, count_string_online bigint, cycle_count bigint, avg_efficiency numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
WITH
system_strings AS (
    SELECT string_id
    FROM meta.vw_string
    WHERE system_id = in_system_id
),

string_count AS (
    SELECT COUNT(*)::bigint AS string_count
    FROM system_strings
),

group_count AS (
    SELECT COUNT(*)::bigint AS child_count, gt.group_name
    FROM meta.group_levels p
    JOIN meta.group_types gt ON gt.group_type_id = p.group_type_id
    WHERE p.level_num = 1
      AND p.system_id = in_system_id
      AND p.logical_delete_ind = false
    GROUP BY gt.group_name
),

nameplate_sum AS (
    SELECT SUM(nameplate_energy) AS total_nameplate_energy
    FROM meta.vw_system
    WHERE system_id = in_system_id
),

latest_power AS (
    SELECT
        ss.string_id,
        p.string_current_avg,
        p.string_power,
        p.bucket
    FROM system_strings ss
    JOIN LATERAL (
        SELECT string_current_avg, string_power, bucket
        FROM tsdata.string_power_minute p
        WHERE p.string_id = ss.string_id
          AND p.bucket >= now() - interval '30 minutes'
        ORDER BY p.bucket DESC
        LIMIT 1
    ) p ON true
),

string_power_stats AS (
    SELECT
        COUNT(*) FILTER (WHERE string_current_avg <> 0) AS string_active_count,
        COUNT(*) FILTER (WHERE string_current_avg = 0)  AS string_inactive_count,
        COUNT(*) FILTER (WHERE string_power < 0)        AS count_string_charging,
        COUNT(*) FILTER (WHERE string_power > 0)        AS count_string_discharging
    FROM latest_power
),

latest_soc AS (
    SELECT
        ss.string_id,
        s.soc_avg,
        s.soc_min,
        s.soc_max
    FROM system_strings ss
    JOIN LATERAL (
        SELECT soc_avg, soc_min, soc_max
        FROM tsdata.soc_data_minute_avg s
        WHERE s.string_id = ss.string_id
          AND s.bucket BETWEEN NOW() - INTERVAL '1 day' AND NOW()
        ORDER BY s.bucket DESC
        LIMIT 1
    ) s ON true
),

soc_agg AS (
    SELECT
        ROUND(AVG(s.soc_avg),2) AS avg_soc,
        ROUND(MIN(s.soc_min),2) AS min_soc,
        ROUND(MAX(s.soc_max),2) AS max_soc,
        ROUND(AVG((sys.nameplate_energy * s.soc_avg)/100),2) AS total_stored_energy
    FROM latest_soc s
    JOIN meta.vw_system sys ON sys.system_id = in_system_id
),

latest_temp AS (
    SELECT
        ss.string_id,
        t.temp_avg,
        t.temp_min,
        t.temp_max,
        t.bucket
    FROM system_strings ss
    JOIN LATERAL (
        SELECT temp_avg, temp_min, temp_max, bucket
        FROM tsdata.temperature_data_minute t
        WHERE t.string_id = ss.string_id
          AND t.bucket >= now() - interval '1 day'
        ORDER BY t.bucket DESC
        LIMIT 1
    ) t ON true
),

temp_agg AS (
    SELECT
        MIN(temp_min)::numeric AS min_temperature,
        MAX(temp_max)::numeric AS max_temperature,
        ROUND(AVG(temp_avg),2) AS avg_temperature
    FROM latest_temp
),

temp_min_string AS (
    SELECT string_id
    FROM latest_temp
    ORDER BY temp_min, bucket DESC
    LIMIT 1
),

temp_max_string AS (
    SELECT string_id
    FROM latest_temp
    ORDER BY temp_max DESC, bucket DESC
    LIMIT 1
),


step_energy_data AS (
    SELECT
        SUM(CASE WHEN step_type_id = 3 THEN energy_sum END) AS global_discharge_energy,
        SUM(CASE WHEN step_type_id = 2 THEN energy_sum END) AS global_charge_energy
    FROM tsdata.step_hourly sd
    JOIN system_strings ss ON ss.string_id = sd.string_id
    WHERE sd.bucket BETWEEN in_start_date AND in_end_date
),


cycle_duration_data AS (
    SELECT
        ROUND(
            AVG(sc.total_discharge_duration / NULLIF(sc.string_count,0)),
        2) AS global_discharge_duration,

        SUM(COALESCE(sc.total_charge_duration,0) + COALESCE(sc.total_discharge_duration,0))::bigint AS total_duration,

        COUNT(*)::bigint AS total_cycles,

        COUNT(*) FILTER (
            WHERE (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 4
        ) AS c_lt_4,

        COUNT(*) FILTER (
            WHERE (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 4
              AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 6
        ) AS c_4_6,

        COUNT(*) FILTER (
            WHERE (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 6
              AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 10
        ) AS c_6_10,

        COUNT(*) FILTER (
            WHERE (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 10
        ) AS c_gt_10
    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date
),


event_counts AS (
    SELECT
        SUM((et.severity = 1)::int)::bigint AS fault_count,
        SUM((et.severity = 2)::int)::bigint AS warning_count
    FROM tsdata.event_data e
    JOIN meta.event_types et ON et.event_type_id = e.event_type_id
    JOIN system_strings ss ON ss.string_id = e.string_id
),

last_data_entry AS (
    SELECT MAX(bucket) AS last_entry
    FROM (
        SELECT bucket FROM latest_power
        UNION ALL
        SELECT bucket FROM latest_temp
    ) x
),

online_strings AS (
    SELECT COUNT(*)::bigint AS online_string_count
    FROM latest_power
    WHERE bucket >= NOW() - interval '15 minutes'
),

cycle_data AS (
    SELECT
        COUNT(*)::bigint AS cycle_count,
        ROUND(100.0 * AVG(sc.efficiency),2) AS avg_efficiency
    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date
)

SELECT
    gc.child_count,
    gc.group_name,
    sc.string_count,
    sps.string_active_count,
    sps.string_inactive_count,
    ns.total_nameplate_energy,
    soc.total_stored_energy,
    soc.avg_soc,
    soc.min_soc,
    soc.max_soc,
    ROUND(sed.global_discharge_energy,2),
    ROUND(sed.global_charge_energy,2),
    ROUND(100.0 * cdd.c_lt_4  / NULLIF(cdd.total_cycles,0),2),
    ROUND(100.0 * cdd.c_4_6   / NULLIF(cdd.total_cycles,0),2),
    ROUND(100.0 * cdd.c_6_10  / NULLIF(cdd.total_cycles,0),2),
    ROUND(100.0 * cdd.c_gt_10 / NULLIF(cdd.total_cycles,0),2),
    cdd.total_duration,
    cdd.global_discharge_duration,
    ev.fault_count,
    ev.warning_count,
    COALESCE(ev.fault_count + ev.warning_count,0),
    CASE WHEN lde.last_entry < now() - interval '15 minutes' THEN 0 ELSE sps.count_string_charging END,
    CASE WHEN lde.last_entry < now() - interval '15 minutes' THEN 0 ELSE sps.count_string_discharging END,
    CASE
        WHEN lde.last_entry < now() - interval '15 minutes' THEN 'Unknown'
        WHEN sps.count_string_charging > sps.count_string_discharging THEN 'Charging'
        WHEN sps.count_string_charging < sps.count_string_discharging THEN 'Discharging'
        ELSE 'Resting'
    END,
    CASE
        WHEN lde.last_entry > now() - interval '15 minutes' THEN 'Online'
        ELSE 'Offline'
    END,
    ta.min_temperature,
    tmin.string_id,
    ta.max_temperature,
    tmax.string_id,
    ta.avg_temperature,
    lde.last_entry,
    os.online_string_count,
    cd.cycle_count,
    cd.avg_efficiency
FROM (SELECT 1) base
LEFT JOIN group_count gc ON true
LEFT JOIN string_count sc ON true
LEFT JOIN nameplate_sum ns ON true
LEFT JOIN soc_agg soc ON true
LEFT JOIN string_power_stats sps ON true
LEFT JOIN step_energy_data sed ON true
LEFT JOIN cycle_duration_data cdd ON true
LEFT JOIN event_counts ev ON true
LEFT JOIN temp_agg ta ON true
LEFT JOIN temp_min_string tmin ON true
LEFT JOIN temp_max_string tmax ON true
LEFT JOIN last_data_entry lde ON true
LEFT JOIN online_strings os ON true
LEFT JOIN cycle_data cd ON true;

END;
$function$
;



GRANT ALL ON FUNCTION api.get_system_summary(int4, timestamptz, timestamptz) TO customer_role;
