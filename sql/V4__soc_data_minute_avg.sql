CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.soc_data_minute_avg
WITH (timescaledb.continuous) AS
SELECT string_id,
   time_bucket(INTERVAL '1 minute', clock_time) AS bucket,
   avg((soc01 + soc02 + soc03 + soc04 + soc05 + soc06 + soc07 + soc08 + soc09 + soc10 +
            soc11 + soc12 + soc13 + soc14 + soc15 + soc16 + soc17 + soc18 + soc19 + soc20 +
            soc21 + soc22 + soc23 + soc24 + soc25 + soc26 + soc27 + soc28)/28) as soc_avg,
   min((soc01 + soc02 + soc03 + soc04 + soc05 + soc06 + soc07 + soc08 + soc09 + soc10 +
            soc11 + soc12 + soc13 + soc14 + soc15 + soc16 + soc17 + soc18 + soc19 + soc20 +
            soc21 + soc22 + soc23 + soc24 + soc25 + soc26 + soc27 + soc28)/28) as soc_min,
   max((soc01 + soc02 + soc03 + soc04 + soc05 + soc06 + soc07 + soc08 + soc09 + soc10 +
            soc11 + soc12 + soc13 + soc14 + soc15 + soc16 + soc17 + soc18 + soc19 + soc20 +
            soc21 + soc22 + soc23 + soc24 + soc25 + soc26 + soc27 + soc28)/28) as soc_max
FROM tsdata.soc_data
GROUP BY string_id, bucket
ORDER BY string_id, bucket desc
WITH NO DATA;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_minute_avg'and view_schema='tsdata'
    ) THEN

    REFRESH MATERIALIZED VIEW tsdata.soc_data_minute_avg;

 END IF;
END$$;
