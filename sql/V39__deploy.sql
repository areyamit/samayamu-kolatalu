-- GENERATED from release/V39.txt. Do not edit it manually.

-- >>> api_endpoints/system/api__get_system_detailed_soc_trend.sql
-- DROP FUNCTION api.get_system_detailed_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_soc_trend(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_id integer, parent_name text, avg_soc numeric, min_soc numeric, max_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  -- MINUTE
  IF in_time_bucket = 'minute' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int  AS in_system_id,
        in_start_date::timestamptz AS in_start_date,
        in_end_date::timestamptz   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('5 minutes', bdd.bucket,tz) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' || lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.soc_avg), 1) AS avg_soc,
      ROUND(MIN(bdd.soc_min), 1) AS min_soc,
      ROUND(MAX(bdd.soc_max), 1) AS max_soc
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.soc_data_minute_avg bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('5 minutes', bdd.bucket,tz),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- HOURLY
  ELSIF in_time_bucket = 'hourly' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int  AS in_system_id,
        in_start_date::timestamptz AS in_start_date,
        in_end_date::timestamptz   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 hour', bdd.bucket,tz) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' || lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.soc_avg), 1) AS avg_soc,
      ROUND(MIN(bdd.soc_min), 1) AS min_soc,
      ROUND(MAX(bdd.soc_max), 1) AS max_soc
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.soc_data_hourly_avg bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 hour', bdd.bucket,tz),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- DAILY (default)
  ELSE
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int  AS in_system_id,
        in_start_date::timestamptz AS in_start_date,
        in_end_date::timestamptz   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 day', bdd.bucket,tz) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' || lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.soc_avg), 1) AS avg_soc,
      ROUND(MIN(bdd.soc_min), 1) AS min_soc,
      ROUND(MAX(bdd.soc_max), 1) AS max_soc
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.soc_data_daily_avg bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 day', bdd.bucket,tz),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;
  END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_detailed_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;

-- >>> api_endpoints/system/api__get_system_detailed_temperature_trend.sql
-- DROP FUNCTION api.get_system_detailed_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar);

CREATE OR REPLACE FUNCTION api.get_system_detailed_temperature_trend(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, group_id integer, parent_name text, avg_temp numeric, min_temp numeric, max_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
  -- MINUTE
  IF in_time_bucket = 'minute' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int        AS in_system_id,
        in_start_date::timestamptz AS in_start_date,
        in_end_date::timestamptz   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('5 minutes', bdd.bucket,tz) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' ||
       lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.temp_avg), 1) AS avg_temp,
      ROUND(MIN(bdd.temp_min), 1) AS min_temp,
      ROUND(MAX(bdd.temp_max), 1) AS max_temp
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.temperature_data_minute bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('5 minutes', bdd.bucket,tz),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- HOURLY
  ELSIF in_time_bucket = 'hourly' THEN
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int        AS in_system_id,
        in_start_date::timestamptz AS in_start_date,
        in_end_date::timestamptz   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 hour', bdd.bucket,tz) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' ||
       lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.temp_avg), 1) AS avg_temp,
      ROUND(MIN(bdd.temp_min), 1) AS min_temp,
      ROUND(MAX(bdd.temp_max), 1) AS max_temp
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.temperature_data_hourly bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 hour', bdd.bucket,tz),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;

  -- DAILY (default)
  ELSE
    RETURN QUERY
    WITH params AS (
      SELECT 
        in_system_id::int        AS in_system_id,
        in_start_date::timestamptz AS in_start_date,
        in_end_date::timestamptz   AS in_end_date
    )
    SELECT
      time_bucket_gapfill('1 day', bdd.bucket,tz) AS bucket,
      ggh.l1_group_id AS group_id,
      (rtrim(ggh.l1_group_name,'s') || ' ' ||
       lpad(ggh.l1_group_instance::text, 2, '0')) AS parent_name,
      ROUND(AVG(bdd.temp_avg), 1) AS avg_temp,
      ROUND(MIN(bdd.temp_min), 1) AS min_temp,
      ROUND(MAX(bdd.temp_max), 1) AS max_temp
    FROM params p
    JOIN api.get_group_hierarchy(0, p.in_system_id) ggh ON TRUE
    JOIN meta.vw_string st
      ON st.group_id = ggh.leaf_group_id
    JOIN tsdata.temperature_data_daily bdd
      ON bdd.string_id = st.string_id
    WHERE bdd.bucket BETWEEN p.in_start_date AND p.in_end_date
    GROUP BY
      time_bucket_gapfill('1 day', bdd.bucket,tz),
      ggh.l1_group_id, ggh.l1_group_name, ggh.l1_group_instance
    ORDER BY bucket, parent_name;
  END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_detailed_temperature_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
-- >>> api_endpoints/string/system/api__get_system_power_voltage_current_trend.sql
