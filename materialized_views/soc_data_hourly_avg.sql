CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.soc_data_hourly_avg
WITH (timescaledb.continuous) AS
SELECT string_id,
   time_bucket(INTERVAL '1 hour', clock_time) AS bucket,
   avg((soc01 + soc02 + soc03 + soc04 + soc05 + soc06 + soc07 + soc08 + soc09 + soc10 +
            soc11 + soc12 + soc13 + soc14 + soc15 + soc16 + soc17 + soc18 + soc19 + soc20 +
            soc21 + soc22 + soc23 + soc24 + soc25 + soc26 + soc27 + soc28)/28) as soc_avg,
   min(least(soc01 , soc02 , soc03 , soc04 , soc05 , soc06 , soc07 , soc08 , soc09 , soc10 ,
            soc11 , soc12 , soc13 , soc14 , soc15 , soc16 , soc17 , soc18 , soc19 , soc20 ,
            soc21 , soc22 , soc23 , soc24 , soc25 , soc26 , soc27 , soc28)) as soc_min,
   max(greatest(soc01 , soc02 , soc03 , soc04 , soc05 , soc06 , soc07 , soc08 , soc09 , soc10 ,
            soc11 , soc12 , soc13 , soc14 , soc15 , soc16 , soc17 , soc18 , soc19 , soc20 ,
            soc21 , soc22 , soc23 , soc24 , soc25 , soc26 , soc27 , soc28)) as soc_max
FROM tsdata.soc_data
GROUP BY string_id, bucket
ORDER BY string_id, bucket desc;

CREATE INDEX IF NOT EXISTS soc_data_hourly_avg_index ON tsdata.soc_data_hourly_avg (string_id, bucket);



DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_hourly_avg'and view_schema='tsdata'
    ) THEN

SELECT add_continuous_aggregate_policy('tsdata.soc_data_hourly_avg',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '10 minutes');

 END IF;
END$$;

GRANT SELECT ON TABLE tsdata.soc_data_hourly_avg TO customer_role;
