-- GENERATED from release/V67.txt. Do not edit it manually.

-- >>> api_endpoints/customer/api__get_customer_detailed_discharge_trend.sql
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

-- >>> api_endpoints/customer/api__get_customer_duration_trend.sql
-- DROP FUNCTION api.get_customer_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_customer_duration_trend(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    IF in_time_bucket = 'minute' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '5 minutes',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(AVG(sc.total_discharge_duration), 2) AS avg_discharge_duration
        FROM tsdata.system_cycle sc
        JOIN meta.vw_system sys 
            ON sys.system_id = sc.system_id
        WHERE sys.customer_id = in_customer_id
          AND sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSIF in_time_bucket = 'hourly' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 hour',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(AVG(sc.total_discharge_duration), 2) AS avg_discharge_duration
        FROM tsdata.system_cycle sc
        JOIN meta.vw_system sys 
            ON sys.system_id = sc.system_id
        WHERE sys.customer_id = in_customer_id
          AND sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSE

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 day',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(AVG(sc.total_discharge_duration), 2) AS avg_discharge_duration
        FROM tsdata.system_cycle sc
        JOIN meta.vw_system sys 
            ON sys.system_id = sc.system_id
        WHERE sys.customer_id = in_customer_id
          AND sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_customer_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/customer/api__get_customer_summary.sql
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

-- >>> api_endpoints/customer/api__get_system_list.sql
-- DROP FUNCTION api.get_system_list(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_list(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(customer_name text, system_id integer, system_name text, count_string bigint, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN

RETURN QUERY

with string_list as (
    select str.string_id,s.system_id,s.customer_id,s.system_name
    from meta.strings str
    join meta.vw_system s on str.system_id = s.system_id
    where s.customer_id = in_customer_id
),

soc_data as (
    select distinct on (tdh.string_id)
        tdh.string_id,
        tdh.bucket,
        tdh.soc_avg,
        tdh.soc_min,
        tdh.soc_max,
        sl.system_id
    from string_list sl
    join tsdata.soc_data_minute_avg tdh
        on sl.string_id = tdh.string_id
    where tdh.bucket between (NOW() - INTERVAL '1 days') AND NOW()
    order by tdh.string_id, tdh.bucket desc
),

str_count as (
    select count(s.*)::bigint as string_count, s.system_id
    from string_list s
    group by s.system_id
),

agg_soc_data as (
    select socd.system_id, round(avg(socd.soc_avg),2) as avg_soc
    from soc_data socd
    group by socd.system_id
),

/* Energy still from step tables */
step_data as (
    select
        stl.system_id,
        stl.customer_id,
        stl.system_name,
        (sum(case when sd.step_type_id=3 then sd.energy_sum else 0 end))::numeric as global_discharge_energy,
        (sum(case when sd.step_type_id=2 then sd.energy_sum else 0 end))::numeric as global_charge_energy
    from string_list stl
    join tsdata.step_hourly sd
        on stl.string_id = sd.string_id
    where sd.bucket between in_start_date and in_end_date
    group by stl.system_id,stl.customer_id,stl.system_name
),

/* NEW: duration from system_cycle */
cycle_data as (
    select
        sc.system_id,
        round(avg(sc.total_discharge_duration),2)::numeric as avg_duration
    from tsdata.system_cycle sc
    where sc.completed = TRUE
      and sc.start_time between in_start_date and in_end_date
    group by sc.system_id
),

string_latest as (
    select distinct on (spm.string_id)
        spm.string_id,
        spm.string_current_avg,
        spm.bucket,
        sls.system_id
    from tsdata.string_power_minute spm
    join string_list sls on sls.string_id = spm.string_id
    where spm.bucket between (NOW() - INTERVAL '1 days') AND NOW()
    order by spm.string_id, spm.bucket desc
),

system_status as (
    select
        stl.system_id,
        case
            when max(stl.bucket) >= (NOW() - INTERVAL '15 minutes') then 'online'
            else 'Offline'
        end as status
    from string_latest stl
    group by stl.system_id
)

select
    vc.customer_name,
    sys.system_id,
    sys.system_name,
    coalesce(strc.string_count,0),
    round(coalesce(sd.global_charge_energy,0),2),
    round(coalesce(sd.global_discharge_energy,0),2),
    round(coalesce(cd.avg_duration,0),2),
    round(coalesce(soc.avg_soc,0),2),
    coalesce(ss.status,'Offline')

from meta.vw_system sys
join meta.vw_customer vc on vc.customer_id = sys.customer_id
left join step_data sd on sd.system_id = sys.system_id
left join cycle_data cd on cd.system_id = sys.system_id
left join system_status ss on ss.system_id = sys.system_id
left join agg_soc_data soc on soc.system_id = sys.system_id
left join str_count strc on strc.system_id = sys.system_id

where sys.customer_id = in_customer_id;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_list(int4, timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/group/api__get_group_detailed_duration_trend.sql
-- DROP FUNCTION api.get_group_detailed_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_detailed_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_name text, group_type text, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 

IF in_time_bucket = 'minute' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),

        (gh.l1_group_name || ' ' || LPAD(gh.l1_group_instance::TEXT,2,'0')) AS group_name,
        gh.l1_group_name AS group_type,

        ROUND(AVG(sc.average_discharge_duration),1) AS avg_discharge_duration

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id
    JOIN api.get_group_hierarchy(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        gh.l1_group_name,
        gh.l1_group_instance

    ORDER BY 1,2;



ELSIF in_time_bucket = 'hourly' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),

        (gh.l1_group_name || ' ' || LPAD(gh.l1_group_instance::TEXT,2,'0')),
        gh.l1_group_name,

        ROUND(AVG(sc.average_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id
    JOIN api.get_group_hierarchy(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        gh.l1_group_name,
        gh.l1_group_instance

    ORDER BY 1,2;



ELSE

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),

        (gh.l1_group_name || ' ' || LPAD(gh.l1_group_instance::TEXT,2,'0')),
        gh.l1_group_name,

        ROUND(AVG(sc.average_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id
    JOIN api.get_group_hierarchy(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        gh.l1_group_name,
        gh.l1_group_instance

    ORDER BY 1,2;

END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_detailed_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/group/api__get_group_duration_trend.sql
-- DROP FUNCTION api.get_group_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_group_duration_trend(in_group_id integer, in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 

IF in_time_bucket = 'minute' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.avg_discharging_duration_hours),1)

    FROM tsdata.system_cycle sc
    JOIN meta.vw_string st
        ON st.system_id = sc.system_id
    JOIN api.get_group_details(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSIF in_time_bucket = 'hourly' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.avg_discharging_duration_hours),1)

    FROM tsdata.system_cycle sc
    JOIN meta.vw_string st
        ON st.system_id = sc.system_id
    JOIN api.get_group_details(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSE

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.avg_discharging_duration_hours),1)

    FROM tsdata.system_cycle sc
    JOIN meta.vw_string st
        ON st.system_id = sc.system_id
    JOIN api.get_group_details(in_group_id,in_system_id) gh
        ON st.group_id = gh.leaf_group_id

    WHERE sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;

END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_duration_trend(int4, int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_duration_trend.sql
-- DROP FUNCTION api.get_fleet_duration_trend(timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_fleet_duration_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    IF in_time_bucket = 'minute' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '5 minutes',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(AVG(sc.total_discharge_duration),1) AS avg_discharge_duration
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSIF in_time_bucket = 'hourly' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 hour',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(AVG(sc.total_discharge_duration),1) AS avg_discharge_duration
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSE

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 day',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(AVG(sc.total_discharge_duration),1) AS avg_discharge_duration
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_duration_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_list.sql
-- DROP FUNCTION api.get_fleet_list(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_list(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(customer_id integer, customer_name text, system_id integer, system_name text, sys_latitude double precision, sys_longitude double precision, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Base list of strings with their parent system and customer
with string_list as(
		select str.string_id,s.system_id,s.customer_id,s.system_name
		from meta.vw_string str
 		JOIN meta.vw_system s ON str.system_id =s.system_id
),
 -- Latest SOC (State of Charge) readings from previous 24 hours
soc_data as (
		select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,sl.system_id
		from string_list sl
		join tsdata.soc_data_minute_avg tdh   on sl.string_id=tdh.string_id
		where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
		order by tdh.string_id, tdh.bucket desc
),
-- System-level SOC averages
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data socd
		group by socd.system_id
),
-- Energy step data aggregated to kWh
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS global_discharge_energy,
			sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS global_charge_energy,
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration
		from  string_list stl
		join tsdata.step_hourly sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND in_end_date
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Latest data readings for status determination (data in last 15 minutes)
string_latest as (
		select distinct on (spmm.string_id) spmm.string_id, spmm.bucket,spmm.string_current_avg,strl.system_id
		from string_list strl
		join tsdata.string_power_minute spmm   on strl.string_id=spmm.string_id
		where spmm.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
		order by spmm.string_id, spmm.bucket desc
),
-- System status based on data availability (data in last 15 minutes)
system_status AS (
    	SELECT strl.system_id,
				CASE
            WHEN MAX(strl.bucket) >= (NOW() - INTERVAL '15 minutes') THEN 'online'  -- Data received in last 15 minutes
            ELSE 'Offline'   -- No data in last 15 minutes
        END AS status
    	FROM string_latest strl
    	GROUP BY strl.system_id
)
-- Final aggregation with customer context
select vc.customer_id,vc.customer_name,vs.system_id,vs.system_name,vs.location_lat,vs.location_long,round(std.global_charge_energy,2),round(std.global_discharge_energy,2),std.avg_duration ,soc.avg_soc, ss.status
from meta.vw_customer vc
join meta.vw_system vs on vs.customer_id=vc.customer_id
left join step_data std on std.system_id=vs.system_id
left join system_status ss on vs.system_id=ss.system_id
left join agg_soc_data soc on vs.system_id=soc.system_id;
END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_list(timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/overview/api__get_fleet_runtime_trend.sql
-- DROP FUNCTION api.get_fleet_runtime_trend(timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_fleet_runtime_trend(in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, total_discharge_run_time numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

    IF in_time_bucket = 'minute' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '5 minutes',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(SUM(sc.total_charge_duration + sc.total_discharge_duration),1) AS total_discharge_run_time
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSIF in_time_bucket = 'hourly' THEN

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 hour',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(SUM(sc.total_charge_duration + sc.total_discharge_duration),1) AS total_discharge_run_time
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    ELSE

        RETURN QUERY
        SELECT
            time_bucket_gapfill(
                '1 day',
                sc.start_time,
                start  => in_start_date,
                finish => in_end_date,
                timezone => tz
            ) AS bucket,
            ROUND(SUM(sc.total_charge_duration + sc.total_discharge_duration),1) AS total_discharge_run_time
        FROM tsdata.system_cycle sc
        WHERE sc.completed = TRUE
          AND sc.start_time BETWEEN in_start_date AND in_end_date
        GROUP BY bucket
        ORDER BY bucket;

    END IF;

END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_runtime_trend(timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/overview/api__get_fleet_summary.sql
-- DROP FUNCTION api.get_fleet_summary(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_summary(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_customer bigint, count_system bigint, sum_nameplate numeric, global_discharge_energy numeric, global_charge_energy numeric, average_discharge_duration numeric, discharge_percentage_less_4 numeric, discharge_percentage_between_4_6 numeric, discharge_percentage_between_6_10 numeric, discharge_percentage_greater_10 numeric, global_run_time_hours bigint, total_stored_energy numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_soh numeric, min_soh numeric, max_soh numeric, min_temperature numeric, min_temperature_system_id integer, max_temperature numeric, max_temperature_system_id integer, avg_temperature numeric, total_strings bigint, online_strings bigint, active_strings bigint, cycle_count bigint, avg_efficiency numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
		RETURN QUERY 
		-- Count total number of systems
		with customer_count as (		
				select count(*) as customer_count from meta.vw_customer 
			),
			-- Count total number of systems
			system_count as (
				select count(*) as system_count from meta.vw_system	
			),
			-- Get total nameplate energy for all systems
			nameplate_sum as (
				SELECT sum(s.nameplate_energy) AS total_nameplateenergy
   				FROM meta.vw_system s
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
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
			
			        ROUND(
			            AVG(sc.total_discharge_duration / NULLIF(sc.string_count,0)),
			        2)::numeric AS global_discharge_duration,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 4
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_less_than_4,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 4
			                     AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 6
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_between_4_and_6,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 6
			                     AND (sc.total_discharge_duration / NULLIF(sc.string_count,0)) < 10
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_between_6_and_10,
			
			        ROUND(
			            100.0 * SUM(
			                CASE WHEN (sc.total_discharge_duration / NULLIF(sc.string_count,0)) >= 10
			                THEN 1 ELSE 0 END
			            ) / NULLIF(COUNT(*),0),
			        2) AS percent_greater_than_10
			
			    FROM tsdata.system_cycle sc
			    JOIN system_string_count ssc
			         ON sc.system_id = ssc.system_id
			
			    WHERE sc.completed = TRUE
			      AND sc.start_time BETWEEN in_start_date AND in_end_date
			),
			step_data_chr as (
				select 
						(sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END))::numeric AS global_charge_energy,
		   			SUM(ABS(avg_duration))::bigint  as total_duration
				from  meta.vw_string s
				join tsdata.step_hourly sd on s.string_id=sd.string_id
				--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id 
				where sd.bucket between in_start_date AND in_end_date
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_data as (
				
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max,str.system_id
				from meta.vw_string str
				join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
 				JOIN meta.vw_system s ON str.system_id =s.system_id
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
			),
			str_energy as(
				select (avg(soc_avg)*s.nameplate_energy )/100 as stored_energy
				from soc_data sc
				JOIN meta.vw_system s ON sc.system_id =s.system_id 
				group by sc.system_id,s.nameplate_energy 
			),
			avg_storedenergy as(
			select round(sum(stored_energy),2) as total_stored_energy from str_energy
			),
			-- Aggregate SOC metrics across all strings
			agg_soc_data as (
				select Round(avg(soc_avg),2)  as avg_soc,Round(min(soc_min),2) as min_soc,Round(max(soc_max),2) as max_soc 
					   --,Round(avg(stored_energy),2) as total_stored_energy
				from soc_data
			),
			/*-- Get latest State of Charge (SOH) data for each string
			soh_latest as(
					select  distinct on (soh.string_id) soh.string_id, soh.clock_time , 
					(CASE WHEN soh.string_soh = 0 THEN 100 ELSE 0 END) as soh_latest 
						from  tsdata.step_soh_data soh  
					JOIN meta.vw_string sl ON sl.string_id = soh.string_id
					where 
						soh.clock_time between (in_end_date - INTERVAL '1 days' ) and in_end_date 
					order by soh.string_id, soh.clock_time desc 
			),
			-- Aggregate SOH metrics across all strings
			soh_data as(
					select Round(avg(soh_latest),2)  as avg_soh,Round(min(soh_latest),2) as min_soh ,Round(max(soh_latest),2) as max_soh
					from soh_latest
			)*/
			
			soh_data as(
					select 0.0  as avg_soh, 0.0 as min_soh ,0.0 as max_soh
					
			),
			-- String count
			total_strings AS (
			    SELECT COUNT(*) AS total_strings
			    FROM meta.vw_string
			),

			online_strings AS (
			    SELECT COUNT(DISTINCT sp.string_id) AS online_strings
			    FROM meta.vw_string s
			    JOIN tsdata.string_power_minute sp 
			         ON s.string_id = sp.string_id
			    WHERE sp.bucket >= NOW() - INTERVAL '15 minutes'
			),
			active_strings AS (
			    SELECT COUNT(DISTINCT sp.string_id) AS active_strings
			    FROM meta.vw_string s
			    JOIN tsdata.string_power_minute sp 
			         ON s.string_id = sp.string_id
			    WHERE sp.bucket >= NOW() - INTERVAL '15 minutes'
			      AND sp.string_current_avg IS NOT NULL
			      AND sp.string_current_avg <> 0
			),
			cycle_data AS (
			    SELECT 
			        COUNT(*)::bigint           AS cycle_count,
			        ROUND(100.0 * AVG(sc.efficiency),2)::numeric AS avg_efficiency
			    FROM tsdata.system_cycle sc
			    JOIN meta.vw_system s 
			         ON sc.system_id = s.system_id
			    WHERE sc.start_time BETWEEN in_start_date AND in_end_date
			      AND sc.completed = TRUE
			),


			-- Latest temperature for each string
temp_latest AS (
    SELECT DISTINCT ON (td.string_id)
        td.string_id,
        td.bucket,
        td.temp_avg,
        td.temp_min,
        td.temp_max,
        str.system_id
    FROM meta.vw_string str
    JOIN tsdata.temperature_data_minute td 
        ON str.string_id = td.string_id
    WHERE td.bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
    ORDER BY td.string_id, td.bucket DESC
),

-- Snapshot min & max temperature across strings
-- Snapshot min & max temperature across strings
temp_agg AS (
    SELECT 
        MIN(temp_min) AS min_temperature,
        MAX(temp_max) AS max_temperature
    FROM temp_latest
),

-- System with lowest latest temperature
temp_min_system AS (
    SELECT 
        t.system_id AS min_temperature_system_id
    FROM temp_latest t
    ORDER BY t.temp_min ASC, t.bucket DESC
    LIMIT 1
),

-- System with highest latest temperature
temp_max_system AS (
    SELECT 
        t.system_id AS max_temperature_system_id
    FROM temp_latest t
    ORDER BY t.temp_max DESC, t.bucket DESC
    LIMIT 1
),

temp_avg_data AS (
    SELECT ROUND(AVG(temp_avg), 2) AS avg_temperature
    FROM temp_latest
)

			
			-- Final aggregated output combining all metrics
	      SELECT
    cc.customer_count        AS count_customer,
    sc.system_count          AS count_system,
    ns.total_nameplateenergy AS sum_nameplate,

    ROUND(sd.global_discharge_energy, 2) AS global_discharge_energy,
    ROUND(stpc.global_charge_energy, 2)  AS global_charge_energy,

    sd.global_discharge_duration          AS average_discharge_duration,
    sd.percent_less_than_4,
    sd.percent_between_4_and_6,
    sd.percent_between_6_and_10,
    sd.percent_greater_than_10,

    stpc.total_duration       AS global_run_time_hours,
    seer.total_stored_energy,

    asd.avg_soc,
    asd.min_soc,
    asd.max_soc,

    sohd.avg_soh,
    sohd.min_soh,
    sohd.max_soh,

    COALESCE(tagg.min_temperature, 0)::numeric AS min_temperature,
    tmins.min_temperature_system_id,

    COALESCE(tagg.max_temperature, 0)::numeric AS max_temperature,
    tmaxs.max_temperature_system_id,

    COALESCE(tavg.avg_temperature, 0)::numeric AS avg_temperature,
	ts.total_strings,
	os.online_strings,
	ac.active_strings,
	cd.cycle_count,
	cd.avg_efficiency


	

FROM (SELECT 1) base
LEFT JOIN customer_count      cc   ON true
LEFT JOIN system_count        sc   ON true
LEFT JOIN nameplate_sum       ns   ON true
LEFT JOIN step_data           sd   ON true
LEFT JOIN step_data_chr       stpc ON true
LEFT JOIN avg_storedenergy    seer ON true
LEFT JOIN agg_soc_data        asd  ON true
LEFT JOIN soh_data            sohd ON true
LEFT JOIN temp_agg            tagg ON true
LEFT JOIN temp_min_system     tmins ON true
LEFT JOIN temp_max_system     tmaxs ON true
LEFT JOIN temp_avg_data       tavg ON true
LEFT JOIN total_strings   ts  ON true
LEFT JOIN online_strings  os  ON true
LEFT JOIN active_strings  ac  ON true
LEFT JOIN cycle_data cd ON true;

 END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_summary(timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/string/api__get_string_duration_trend.sql
-- DROP FUNCTION api.get_string_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_string_duration_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

IF in_time_bucket = 'minute' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSIF in_time_bucket = 'hourly' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSE

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    JOIN meta.strings st
        ON st.system_id = sc.system_id

    WHERE st.string_id = in_string_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;

END IF;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/string/api__get_string_summary.sql
-- DROP FUNCTION api.get_string_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_string_summary(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(count_active_string bigint, count_inactive_string bigint, string_power numeric, avg_soc numeric, min_soc numeric, max_soc numeric, avg_discharge_energy numeric, avg_charge_energy numeric, avg_run_time_hours bigint, avg_discharge_duration numeric, count_fault_event bigint, count_warning_event bigint, count_event bigint, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
 
BEGIN  
 	
		RETURN QUERY 
			
			with string_list as (
			select * from meta.vw_string s where s.string_id = in_string_id
			),
			-- Get latest string measurements (last 24 hours before end_date)
			string_latest as (
				
				select  v.string_id,  v.string_current_avg,Round((v.string_power/1000),2) as string_power
				from tsdata.string_power_minute v
				join string_list s on s.string_id = v.string_id
				where v.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
				order by  v.bucket desc limit 1
			),
			-- Count active/inactive strings based on current readings
			final_string_active_count as (
				select count(string_current_avg) FILTER (WHERE string_current_avg != 0) as string_active_count,
				count(string_current_avg) FILTER (WHERE string_current_avg = 0) as string_inactive_count
				from string_latest
			),
			-- Count system events by severity (temporary implementation)
			event_count as (
				SELECT e.string_id, CASE WHEN et.severity = 1 THEN 1 ELSE 0 END AS faults,
					CASE WHEN et.severity = 2 THEN 1 ELSE 0 END AS warning
				from tsdata.event_data e
				join meta.event_types et on et.event_type_id = e.event_type_id
				join string_list s on s.string_id = e.string_id  
			),
			-- Count active/inactive strings based on current readings
			final_event_count as (
				select sum(faults) as fault_count,
					sum(warning) as warning_count
				from event_count
			),
			-- Get latest State of temperature data for each string
			temp_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg,tdh.temp_min,tdh.temp_max				 
				from string_list strlist
				join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
				where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
				order by tdh.string_id, tdh.bucket desc  
			),
			-- Aggregate SOC metrics 
			temp_data as(
				select Round(avg(temp_avg),2)  as temp_avg,Round(min(temp_min),2) as temp_min ,Round(max(temp_max),2) as temp_max
				from temp_latest
			),
			-- Get latest State of Charge (SOC) data for each string
			soc_latest as(
				select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,
						tdh.soc_min,tdh.soc_max
						from string_list str
						join tsdata.soc_data_minute_avg tdh   on str.string_id=tdh.string_id
						where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
						order by tdh.string_id, tdh.bucket desc
			),
			-- Aggregate SOC metrics 
			soc_data as (
				select Round(avg(soc_avg),2)  as average_soc,Round(min(soc_min),2) as minimum_soc,Round(max(soc_max),2) as maximum_soc		   		
				from soc_latest
			),
			-- Calculate energy and duration metrics for charge/discharge cycles
			step_data as (
			    select
			        COALESCE(sum(sc.energy_discharged),0)::numeric as dis_energy,
			        COALESCE(sum(sc.energy_charged),0)::numeric as chg_energy,
			        ROUND(avg(sc.total_discharge_duration),1)::numeric as avg_discharge_duration,
			        COALESCE(sum(sc.total_discharge_duration),0)::bigint as global_run_time
			    from tsdata.system_cycle sc
			    join string_list s
			        on s.system_id = sc.system_id
			    where sc.completed = TRUE
			      and sc.start_time between in_start_date and in_end_date
			)
			-- Final aggregated output combining all metrics
	        select 
					sac.string_active_count, sac.string_inactive_count,
					Round(vs.string_power,1) as block_power, e.average_soc, e.minimum_soc,  e.maximum_soc,
					round(cd.dis_energy,2), round(cd.chg_energy,2),
					cd.global_run_time as global_run_time_hours, cd.avg_discharge_duration as average_discharge_duration,
					COALESCE(ec.fault_count,0) as fault_event_count, COALESCE(ec.warning_count,0) as warning_event_count, COALESCE(ec.fault_count + ec.warning_count,0) as event_count,
					td.temp_avg, td.temp_min, td.temp_max
				from final_string_active_count sac, soc_data e,step_data cd,final_event_count ec, temp_data td,string_latest vs;

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_string_summary(int4, timestamptz, timestamptz) TO customer_role;
-- >>> api_endpoints/system/api__get_fleet_cycle_list.sql
-- DROP FUNCTION api.get_fleet_cycle_list(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_cycle_list(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(system_id integer, system_name text, customer_id integer, customer_name text, state character varying, cycle_count bigint, total_charged_energy numeric, total_discharged_energy numeric, total_discharged_energy_per_pbu numeric, min_efficiency numeric, max_efficiency numeric, avg_efficiency numeric, total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, total_discharged_plateau_energy_per_pbu numeric, min_plateau_energy_efficiency numeric, max_plateau_energy_efficiency numeric, avg_plateau_energy_efficiency numeric, avg_string_count numeric, min_temperature numeric, max_temperature numeric, avg_temperature numeric, min_charging_duration_hours numeric, max_charging_duration_hours numeric, avg_charging_duration_hours numeric, min_discharging_duration_hours numeric, max_discharging_duration_hours numeric, avg_discharging_duration_hours numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH string_avg_temp as (
		select ss.system_id, ss.string_id,  (CAST(temp01 as BIGINT)+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
			temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
			temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28.0 as avg_temp 
		from tsdata.temperature_data t 
		inner join meta.strings ss 
			on ss.string_id  = t.string_id 
		where t.clock_time >= in_start_date and t.clock_time <= in_end_date
	), temp_data as (
		select t2.system_id, 
			avg(avg_temp) as avg_temp,
			min(avg_temp) as min_temp,
			max(avg_temp) as max_temp
		from string_avg_temp t2
		group by t2.system_id
	), duration_data as (
		select sc2.system_id, 
	        min(sc.total_charge_duration) as min_charging_duration_hours,
	        max(sc.total_charge_duration) as max_charging_duration_hours,
	        avg(sc.total_charge_duration) as avg_charging_duration_hours,
	        min(sc.total_discharge_duration) as min_discharging_duration_hours,
	        max(sc.total_discharge_duration) as max_discharging_duration_hours,
	        avg(sc.total_discharge_duration) as avg_discharging_duration_hours
		from tsdata.string_cycle sc  
		inner join meta.strings s 
			on s.string_id  = sc.string_id
		inner join tsdata.system_cycle sc2 
			on sc2.cycle_id = sc.cycle_id 
		inner join meta.vw_system sy
			on sy.system_id = sc2.system_id 
		where sc2.start_time >= in_start_date and sc2.end_time <= in_end_date
		group by sc2.system_id 
	), system_cycle_data as (
		select s1.system_id, s1.system_name, 
			s1.customer_id, cust.customer_name,
			s1.state,
			count(c.cycle_id) as cycle_count, 
			sum(c.energy_charged) as total_charged_energy, 
			sum(c.energy_discharged) as total_discharged_energy, 
			CASE
				WHEN sum(c.string_count * 28) = 0 THEN 0
				ELSE sum(c.energy_discharged)/sum((c.string_count * 28))
			END AS total_discharged_energy_per_pbu,
			ROUND(100.0 * min(c.efficiency), 2) as min_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_efficiency,
			ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
			sum(c.plateau_energy_charged) as total_charged_plateau_energy, 
			sum(c.plateau_energy_discharged) as total_discharged_plateau_energy, 
			CASE
				WHEN sum(c.string_count * 28) = 0 THEN 0
				ELSE sum(c.plateau_energy_discharged)/sum((c.string_count * 28))
			END AS total_discharged_plateau_energy_per_pbu,
			ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_plateau_energy_efficiency,
			ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_plateau_energy_efficiency,
			ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
			avg(c.string_count) as avg_string_count
		FROM tsdata.system_cycle c
		JOIN meta.vw_system s1 ON c.system_id =s1.system_id
		inner join meta.customers cust ON cust.customer_id = s1.customer_id
		WHERE c.start_time >= in_start_date AND c.end_time <= in_end_date
		GROUP BY s1.system_id, s1.system_name, s1.state, s1.customer_id, cust.customer_name
	)
	select s.system_id, s.system_name, 
		s.customer_id, s.customer_name,
		s.state,
		s.cycle_count, 
		s.total_charged_energy, 
		s.total_discharged_energy, 
		s.total_discharged_energy_per_pbu, 
		s.min_efficiency,
		s.max_efficiency,
		s.avg_efficiency,
		COALESCE(s.total_charged_plateau_energy, s.total_charged_energy) as total_charged_plateau_energy,
		COALESCE(s.total_discharged_plateau_energy, s.total_discharged_energy) as total_discharged_plateau_energy,
		COALESCE(s.total_discharged_plateau_energy_per_pbu, s.total_discharged_energy_per_pbu) as total_discharged_plateau_energy_per_pbu,
		COALESCE(s.min_plateau_energy_efficiency, s.min_efficiency) as min_plateau_energy_efficiency,
		COALESCE(s.max_plateau_energy_efficiency, s.max_efficiency) as max_plateau_energy_efficiency,
		COALESCE(s.avg_plateau_energy_efficiency, s.avg_efficiency) as avg_plateau_energy_efficiency,
		s.avg_string_count,
		td.min_temp as min_temperature,
		td.max_temp as max_temperature,
		td.avg_temp as avg_temperature,
		dd.min_charging_duration_hours,
		dd.max_charging_duration_hours,
		dd.avg_charging_duration_hours,
		dd.min_discharging_duration_hours,
		dd.max_discharging_duration_hours,
		dd.avg_discharging_duration_hours
	FROM system_cycle_data s
	INNER JOIN temp_data td ON td.system_id = s.system_id
	INNER JOIN duration_data dd ON dd.system_id = s.system_id
	ORDER BY s.system_name
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_cycle_list(timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/system/api__get_fleet_cycle_summary.sql
-- DROP FUNCTION api.get_fleet_cycle_summary(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_cycle_summary(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(total_charged_energy numeric, total_discharged_energy numeric, avg_efficiency numeric, total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, avg_plateau_energy_efficiency numeric, avg_temperature numeric, avg_charging_duration_hours numeric, avg_discharging_duration_hours numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH temp_data as (
		select s.system_id,  avg((CAST(temp01 as BIGINT)+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
			temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
			temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28) as avg_temp 
		from tsdata.temperature_data t 
		inner join meta.strings s 
			on s.string_id  = t.string_id 
		where t.clock_time >= in_start_date and t.clock_time <= in_end_date
		group by s.system_id 
	), duration_data as (
		select sc2.system_id, 
			avg(sc.total_charge_duration) as avg_charging_duration_hours,
        	avg(sc.total_discharge_duration) as avg_discharging_duration_hours 
		from tsdata.string_cycle sc  
		inner join meta.strings s 
			on s.string_id  = sc.string_id
		inner join tsdata.system_cycle sc2 
			on sc2.cycle_id = sc.cycle_id 
		inner join meta.vw_system sy
			on sy.system_id = sc2.system_id 
		where sc2.start_time >= in_start_date and sc2.end_time <= in_end_date
		group by sc2.system_id 
	)
	select sum(c.energy_charged) as total_charged_energy, 
		sum(c.energy_discharged) as total_discharged_energy,
		ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
		--sum(c.plateau_energy_charged) as total_charged_plateau_energy, 
		--sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
		--ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
		sum(COALESCE(c.plateau_energy_charged,c.energy_charged)) as total_charged_plateau_energy, 
		sum(COALESCE(c.plateau_energy_discharged, c.energy_discharged)) as total_discharged_plateau_energy, 
		ROUND(100.0 * avg(COALESCE(c.plateau_energy_efficiency, c.efficiency)), 2) as avg_plateau_energy_efficiency,
		avg(td.avg_temp) as avg_temperature,
		avg(dd.avg_charging_duration_hours) as avg_charging_duration_hours,
		avg(dd.avg_discharging_duration_hours) as avg_discharging_duration_hours
	FROM tsdata.system_cycle c
	INNER JOIN temp_data td ON td.system_id = c.system_id
	INNER JOIN duration_data dd ON dd.system_id = c.system_id
	WHERE c.start_time >= in_start_date AND c.end_time <= in_end_date
;
END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_cycle_summary(timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/system/api__get_system_cycle_groups_summary.sql
-- DROP FUNCTION api.get_system_cycle_groups_summary(int4);

CREATE OR REPLACE FUNCTION api.get_system_cycle_groups_summary(in_cycle_id integer)
 RETURNS TABLE(system_id integer, system_name text, start_time timestamp with time zone, end_time timestamp with time zone, total_charged_energy numeric, total_discharged_energy numeric, efficiency numeric, total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, plateau_energy_efficiency numeric, min_charging_duration_hours numeric, max_charging_duration_hours numeric, avg_charging_duration_hours numeric, min_discharging_duration_hours numeric, max_discharging_duration_hours numeric, avg_discharging_duration_hours numeric, string_count integer, avg_cycle_start_soc numeric, avg_cycle_end_soc numeric, nameplate_energy numeric, remaining_energy numeric, unused_energy numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get the summary metrics for this cycle
	WITH cycle_string_data as (
		-- get the charge and discharge duration
		select sc.cycle_id, 
			 min(sc.total_charge_duration) as min_charging_duration_hours, 
	        max(sc.total_charge_duration) as max_charging_duration_hours, 
	        avg(sc.total_charge_duration) as avg_charging_duration_hours, 
	        min(sc.total_discharge_duration) as min_discharging_duration_hours,
	        max(sc.total_discharge_duration) as max_discharging_duration_hours,
	        avg(sc.total_discharge_duration) as avg_discharging_duration_hours
		FROM tsdata.string_cycle sc
		WHERE sc.cycle_id = in_cycle_id -- Filter by input in_cycle_id
		GROUP BY sc.cycle_id
	)
	select c.system_id, sy.system_name, c.start_time,c.end_time,
		c.energy_charged as total_charged_energy,
		c.energy_discharged as total_discharged_energy,
		ROUND(100.0 * c.efficiency, 2) as efficiency,
		--c.plateau_energy_charged as total_charged_plateau_energy,
		--c.plateau_energy_discharged as total_discharged_plateau_energy,
		--c.plateau_energy_efficiency,
		COALESCE(c.plateau_energy_charged, c.energy_charged) as total_charged_plateau_energy,
		COALESCE(c.plateau_energy_discharged, c.energy_discharged) as total_discharged_plateau_energy,
		ROUND(100.0 * COALESCE(c.plateau_energy_efficiency,c.efficiency), 2) as plateau_energy_efficiency,
		scd.min_charging_duration_hours,
		scd.max_charging_duration_hours,
		scd.avg_charging_duration_hours,
		scd.min_discharging_duration_hours,
		scd.max_discharging_duration_hours,
		scd.avg_discharging_duration_hours,
		c.string_count,
		c.start_avg_soc as avg_cycle_start_soc,
		c.end_avg_soc as avg_cycle_end_soc,
		sy.nameplate_energy,
		sy.nameplate_energy * (c.start_avg_soc - c.end_avg_soc) as remaining_energy, --Remaining Energy = (End SoC - Start SoC) * system_nameplate_energy
		c.energy_charged - (c.energy_discharged + (sy.nameplate_energy * (c.start_avg_soc - c.end_avg_soc))) as unused_energy --Unused Energy = (Charge Energy) - (Discharge Energy + Remaining Energy)
	FROM tsdata.system_cycle c
	JOIN meta.vw_system sy ON c.system_id =sy.system_id
	INNER JOIN cycle_string_data scd ON scd.cycle_id = c.cycle_id
	WHERE c.cycle_id = in_cycle_id -- Filter by input in_cycle_id
;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_cycle_groups_summary(int4) TO customer_role;

-- >>> api_endpoints/system/api__get_system_duration_trend.sql
-- DROP FUNCTION api.get_system_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_system_duration_trend(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, avg_discharge_duration numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN

IF in_time_bucket = 'minute' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start  => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '5 minutes',
            sc.start_time,
            tz,
            start  => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSIF in_time_bucket = 'hourly' THEN

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start  => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 hour',
            sc.start_time,
            tz,
            start  => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;



ELSE

    RETURN QUERY
    SELECT
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start  => in_start_date,
            finish => in_end_date
        ),
        ROUND(AVG(sc.total_discharge_duration),1)

    FROM tsdata.system_cycle sc
    WHERE sc.system_id = in_system_id
      AND sc.completed = TRUE
      AND sc.start_time BETWEEN in_start_date AND in_end_date

    GROUP BY
        time_bucket_gapfill(
            '1 day',
            sc.start_time,
            tz,
            start  => in_start_date,
            finish => in_end_date
        )

    ORDER BY 1;

END IF;

END;
$function$
;



GRANT ALL ON FUNCTION api.get_system_duration_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/system/api__get_system_summary.sql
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
