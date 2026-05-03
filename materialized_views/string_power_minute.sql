CREATE MATERIALIZED VIEW IF NOT EXISTS tsdata.string_power_minute
WITH (timescaledb.continuous) AS
SELECT string_id, sensor_location,
	time_bucket(INTERVAL '1 minute', clock_time) AS bucket,
	AVG(string_current * (voltage01+voltage02+voltage03+voltage04+voltage05+
			voltage06+voltage07+voltage08+voltage09+voltage10+
			voltage11+voltage12+voltage13+voltage14+voltage15+
			voltage16+voltage17+voltage18+voltage19+voltage20+
			voltage21+voltage22+voltage23+voltage24+voltage25+
			voltage26+voltage27+voltage28)) as string_power,
	AVG(voltage01+voltage02+voltage03+voltage04+voltage05+
			voltage06+voltage07+voltage08+voltage09+voltage10+
			voltage11+voltage12+voltage13+voltage14+voltage15+
			voltage16+voltage17+voltage18+voltage19+voltage20+
			voltage21+voltage22+voltage23+voltage24+voltage25+
			voltage26+voltage27+voltage28) as string_voltage_sum,
	AVG(string_current) as string_current_avg,
	SUM(bus_voltage) bus_voltage_sum
from tsdata.voltage_data
group by string_id, sensor_location, bucket
ORDER BY string_id, sensor_location, bucket desc;

CREATE INDEX IF NOT EXISTS string_power_minute_index ON tsdata.string_power_minute (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'string_power_minute'and view_schema='tsdata'
    ) THEN
SELECT add_continuous_aggregate_policy('tsdata.string_power_minute',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');

END IF;
END$$;

GRANT SELECT ON TABLE tsdata.string_power_minute TO customer_role;