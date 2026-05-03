CREATE MATERIALIZED VIEW block_data_daily_charging
WITH (timescaledb.continuous) AS
SELECT block_id,
   time_bucket(INTERVAL '1 day', clock_time) AS bucket,
    SUM(CASE WHEN block_power > 0 THEN block_power ELSE Null END) AS charging_power
FROM tsdata.block_data
GROUP BY block_id, bucket
ORDER BY block_id, bucket desc;
       
CREATE MATERIALIZED VIEW block_data_daily_discharging
WITH (timescaledb.continuous) AS
SELECT block_id,
   time_bucket(INTERVAL '1 day', clock_time) AS bucket,
    SUM(CASE WHEN block_power < 0 THEN ABS(block_power) ELSE Null END) AS discharging_power
FROM tsdata.block_data
GROUP BY block_id, bucket
ORDER BY block_id, bucket desc;

CREATE MATERIALIZED VIEW block_data_hourly_charging
WITH (timescaledb.continuous) AS
SELECT block_id,
   time_bucket(INTERVAL '1 hour', clock_time) AS bucket,
    SUM(CASE WHEN block_power > 0 THEN block_power ELSE Null END) AS charging_power
FROM tsdata.block_data
GROUP BY block_id, bucket
ORDER BY block_id, bucket desc;
       
CREATE MATERIALIZED VIEW block_data_hourly_discharging
WITH (timescaledb.continuous) AS
SELECT block_id,
   time_bucket(INTERVAL '1 hour', clock_time) AS bucket,
    SUM(CASE WHEN block_power < 0 THEN ABS(block_power) ELSE Null END) AS discharging_power
FROM tsdata.block_data
GROUP BY block_id, bucket
ORDER BY block_id, bucket desc;

CREATE INDEX block_data_daily_charging_index ON block_data_daily_charging (block_id, bucket);
CREATE INDEX block_data_daily_discharging_index ON block_data_daily_discharging (block_id, bucket);
CREATE INDEX block_data_hourly_charging_index ON block_data_hourly_charging (block_id, bucket);
CREATE INDEX block_data_hourly_discharging_index ON block_data_hourly_discharging (block_id, bucket);


SELECT add_continuous_aggregate_policy('block_data_daily_charging', 
	start_offset => Null,
	end_offset => Null,
    schedule_interval => INTERVAL '1 hour');
	
SELECT add_continuous_aggregate_policy('block_data_daily_discharging',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '1 hour');

SELECT add_continuous_aggregate_policy('block_data_hourly_charging',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '10 minutes');
	
SELECT add_continuous_aggregate_policy('block_data_hourly_discharging',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '10 minutes');
