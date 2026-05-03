-- DROP FUNCTION api.get_customer_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_customer_summary(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_system bigint, count_string bigint, count_string_active bigint, count_string_inactive bigint, sum_nameplate numeric, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, global_discharge_energy numeric, global_charge_energy numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, average_discharge_duration numeric, cycle_count bigint, avg_efficiency numeric)
 LANGUAGE plpgsql
AS $function$

BEGIN
RETURN QUERY 

WITH system_count AS (
    SELECT count(*) AS system_count
    FROM meta.vw_system
    WHERE customer_id = in_customer_id
),

customer_strings AS (
    SELECT DISTINCT ON (s.string_id) s.string_id, s.group_id, s.system_id
    FROM meta.strings s
    JOIN meta.vw_system sy 
        ON sy.system_id = s.system_id  
       AND sy.customer_id = in_customer_id
    ORDER BY s.string_id
),

string_count AS (
    SELECT count(*) AS string_count
    FROM customer_strings
),

customer_nameplate_sum AS (
    SELECT coalesce(sum(nameplate_energy),0) AS total_nameplate_energy
    FROM meta.vw_system 
    WHERE customer_id = in_customer_id
),

string_latest AS (
    SELECT DISTINCT ON (v.string_id) 
        v.string_id, 
        v.bucket, 
        v.string_current_avg
    FROM tsdata.string_power_minute v
    JOIN customer_strings s ON s.string_id = v.string_id
    WHERE v.bucket BETWEEN (NOW() - INTERVAL '1 days') AND NOW()
    ORDER BY v.string_id, v.bucket DESC
),

final_string_active_count AS (
    SELECT 
        count(string_current_avg) FILTER (WHERE string_current_avg != 0) AS string_active_count,
        count(string_current_avg) FILTER (WHERE string_current_avg = 0)  AS string_inactive_count
    FROM string_latest
),

step_data AS (

    WITH system_string_count AS (
        SELECT
            system_id,
            COUNT(*)::numeric AS string_count
        FROM meta.vw_string
        GROUP BY system_id
    )

    SELECT
        COALESCE(SUM(sc.energy_discharged),0)::numeric AS global_discharge_energy,

        COALESCE(
            ROUND(
                AVG(sc.total_discharge_duration / NULLIF(sc.string_count,0)),
            2),
        0)::numeric AS global_discharge_duration,

        COALESCE(
            ROUND(
                100.0 * SUM(
                    CASE
                        WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 4
                        THEN 1 ELSE 0
                    END
                ) / NULLIF(COUNT(*),0),
            2),
        0) AS percent_less_than_4,

        COALESCE(
            ROUND(
                100.0 * SUM(
                    CASE
                        WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 4
                         AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 6
                        THEN 1 ELSE 0
                    END
                ) / NULLIF(COUNT(*),0),
            2),
        0) AS percent_between_4_and_6,

        COALESCE(
            ROUND(
                100.0 * SUM(
                    CASE
                        WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 6
                         AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 10
                        THEN 1 ELSE 0
                    END
                ) / NULLIF(COUNT(*),0),
            2),
        0) AS percent_between_6_and_10,

        COALESCE(
            ROUND(
                100.0 * SUM(
                    CASE
                        WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 10
                        THEN 1 ELSE 0
                    END
                ) / NULLIF(COUNT(*),0),
            2),
        0) AS percent_greater_than_10

    FROM tsdata.system_cycle sc
    JOIN meta.vw_system s
        ON s.system_id = sc.system_id
    JOIN system_string_count ssc
        ON ssc.system_id = sc.system_id

    WHERE s.customer_id = in_customer_id
      AND sc.completed = TRUE
      AND sc.start_time <= in_end_date
      AND sc.end_time   >= in_start_date
),

step_data_chr AS (
    SELECT 
        coalesce(sum(CASE WHEN sd.step_type_id = 2 THEN sd.energy_sum ELSE 0 END),0)::numeric AS global_charge_energy,
        coalesce(sum(abs(sd.avg_duration)),0)::bigint AS total_duration
    FROM customer_strings s
    JOIN tsdata.step_hourly sd ON s.string_id = sd.string_id
    WHERE sd.bucket BETWEEN in_start_date AND in_end_date
      AND sd.step_type_id IN (2,3)
),

soc_data AS (	
    SELECT DISTINCT ON (tdh.string_id)
        tdh.string_id, 
        tdh.bucket,
        tdh.soc_avg,
        tdh.soc_min,
        tdh.soc_max,
        str.system_id
    FROM customer_strings str
    JOIN tsdata.soc_data_minute_avg tdh ON str.string_id = tdh.string_id
    JOIN meta.vw_system s ON str.system_id = s.system_id
    WHERE tdh.bucket BETWEEN (NOW() - INTERVAL '1 days') AND NOW()
    ORDER BY tdh.string_id, tdh.bucket DESC
),

str_energy AS (
    SELECT (avg(soc_avg) * s.nameplate_energy) / 100 AS stored_energy
    FROM soc_data sc
    JOIN meta.vw_system s ON sc.system_id = s.system_id
    GROUP BY sc.system_id, s.nameplate_energy
),

avg_storedenergy AS (
    SELECT round(sum(stored_energy),2) AS total_stored_energy
    FROM str_energy
),

agg_soc_data AS (
    SELECT 
        round(avg(soc_avg),2) AS avg_soc,
        round(min(soc_min),2) AS min_soc,
        round(max(soc_max),2) AS max_soc
    FROM soc_data
),

cycle_data AS (
    SELECT 
        count(*)::bigint AS cycle_count,
        round(100.0 * avg(sc.efficiency),2) AS avg_efficiency
    FROM tsdata.system_cycle sc
    JOIN meta.vw_system s 
        ON sc.system_id = s.system_id
    WHERE s.customer_id = in_customer_id
      AND (sc.completed = TRUE OR sc.completed IS NULL)
      AND sc.start_time <= in_end_date
      AND sc.end_time   >= in_start_date
)

SELECT 
    sc.system_count,
    strc.string_count,
    sac.string_active_count,
    sac.string_inactive_count,
    ns.total_nameplate_energy,
    seer.total_stored_energy,
    asd.avg_soc,
    asd.min_soc,
    asd.max_soc,
    round(stp.global_discharge_energy,2),
    round(stpc.global_charge_energy,2),
    stp.percent_less_than_4,
    stp.percent_between_4_and_6,
    stp.percent_between_6_and_10,
    stp.percent_greater_than_10,
    stpc.total_duration,
    stp.global_discharge_duration,
    cd.cycle_count,
    cd.avg_efficiency
FROM agg_soc_data asd,
     system_count sc,
     string_count strc,
     customer_nameplate_sum ns,
     step_data stp,
     final_string_active_count sac,
     avg_storedenergy seer,
     step_data_chr stpc,
     cycle_data cd;

END;
$function$
;



GRANT ALL ON FUNCTION api.get_customer_summary(int4, timestamptz, timestamptz) TO customer_role;
