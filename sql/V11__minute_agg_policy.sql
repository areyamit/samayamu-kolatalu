DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'current_data_minute_pbu'and view_schema='tsdata'
    ) THEN

    REFRESH MATERIALIZED VIEW tsdata.current_data_minute_pbu;

 END IF;
END$$;
 
CREATE INDEX IF NOT EXISTS voltage_data_minute_pbu_index ON tsdata.voltage_data_minute_pbu (string_id, bucket);


DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'voltage_data_minute_pbu'and view_schema='tsdata'
    ) THEN
SELECT add_continuous_aggregate_policy('tsdata.voltage_data_minute_pbu',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');
END IF;
END$$;

GRANT SELECT ON TABLE tsdata.voltage_data_minute_pbu TO customer_role;

CREATE INDEX IF NOT EXISTS temperature_data_minute_pbu_index ON tsdata.temperature_data_minute_pbu (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_minute_pbu'and view_schema='tsdata'
    ) THEN
SELECT add_continuous_aggregate_policy('tsdata.temperature_data_minute_pbu',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');
END IF;
END$$;

GRANT SELECT ON TABLE tsdata.temperature_data_minute_pbu TO customer_role;

CREATE INDEX IF NOT EXISTS temperature_data_minute_index ON tsdata.temperature_data_minute (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'temperature_data_minute'and view_schema='tsdata'
    ) THEN
SELECT add_continuous_aggregate_policy('tsdata.temperature_data_minute',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');
END IF;
END$$;

GRANT SELECT ON TABLE tsdata.temperature_data_minute TO customer_role;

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

CREATE INDEX IF NOT EXISTS step_minute_index ON tsdata.step_minute (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'step_minute'and view_schema='tsdata'
    ) THEN

SELECT add_continuous_aggregate_policy('tsdata.step_minute',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');

 END IF;
END$$;

GRANT SELECT ON TABLE tsdata.step_minute TO customer_role;


CREATE INDEX IF NOT EXISTS soc_data_minute_pbu_index ON tsdata.soc_data_minute_pbu (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_minute_pbu'and view_schema='tsdata'
    ) THEN

SELECT add_continuous_aggregate_policy('tsdata.soc_data_minute_pbu',
	start_offset => Null,
	end_offset => Null,
   schedule_interval => INTERVAL '30 seconds');
   END IF;
END$$;

GRANT SELECT ON TABLE tsdata.soc_data_minute_pbu TO customer_role;

CREATE INDEX IF NOT EXISTS soc_data_minute_avg_index ON tsdata.soc_data_minute_avg (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'soc_data_minute_avg'and view_schema='tsdata'
    ) THEN

SELECT add_continuous_aggregate_policy('tsdata.soc_data_minute_avg',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');
 END IF;
END$$;

GRANT SELECT ON TABLE tsdata.soc_data_minute_avg TO customer_role;

CREATE INDEX if not exists current_data_minute_pbu_index ON tsdata.current_data_minute_pbu (string_id, bucket);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM timescaledb_information.continuous_aggregates
        WHERE view_name = 'current_data_minute_pbu'and view_schema='tsdata'
    ) THEN

SELECT add_continuous_aggregate_policy('tsdata.current_data_minute_pbu',
	start_offset => Null,
	end_offset => Null,
	schedule_interval => INTERVAL '30 seconds');

 END IF;
END$$;

GRANT SELECT ON TABLE tsdata.current_data_hourly_pbu TO customer_role;
