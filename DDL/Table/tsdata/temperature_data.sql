CREATE TABLE  IF NOT EXISTS tsdata.temperature_data (
	string_id int4 NOT NULL,
	sensor_location int4 NOT NULL,
	clock_time timestamptz NOT NULL,
	temp01 int2 NULL,
	temp02 int2 NULL,
	temp03 int2 NULL,
	temp04 int2 NULL,
	temp05 int2 NULL,
	temp06 int2 NULL,
	temp07 int2 NULL,
	temp08 int2 NULL,
	temp09 int2 NULL,
	temp10 int2 NULL,
	temp11 int2 NULL,
	temp12 int2 NULL,
	temp13 int2 NULL,
	temp14 int2 NULL,
	temp15 int2 NULL,
	temp16 int2 NULL,
	temp17 int2 NULL,
	temp18 int2 NULL,
	temp19 int2 NULL,
	temp20 int2 NULL,
	temp21 int2 NULL,
	temp22 int2 NULL,
	temp23 int2 NULL,
	temp24 int2 NULL,
	temp25 int2 NULL,
	temp26 int2 NULL,
	temp27 int2 NULL,
	temp28 int2 NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
	CONSTRAINT temp_data_string_sensor_location_time_key UNIQUE (string_id, sensor_location, clock_time),
	CONSTRAINT string_describes_data_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON DELETE CASCADE ON UPDATE CASCADE
);
SELECT create_hypertable('tsdata.temperature_data','clock_time');

CREATE INDEX  IF NOT EXISTS temp_string_pbu_idx ON tsdata.temperature_data USING btree (string_id, sensor_location, clock_time DESC);
CREATE INDEX  IF NOT EXISTS temperature_data_clock_time_idx ON tsdata.temperature_data USING btree (clock_time DESC);

-- Table Triggers

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger trg
        JOIN pg_class cls ON trg.tgrelid = cls.oid
        JOIN pg_namespace nsp ON cls.relnamespace = nsp.oid
        WHERE trg.tgname = 'ts_cagg_invalidation_trigger' AND nsp.nspname = 'tsdata'
        AND cls.relname = 'temperature_data'

    ) THEN
        EXECUTE $create_trigger$
            CREATE TRIGGER ts_cagg_invalidation_trigger
            AFTER INSERT OR DELETE OR UPDATE ON tsdata.temperature_data
            FOR EACH ROW
            EXECUTE FUNCTION _timescaledb_functions.continuous_agg_invalidation_trigger();
        $create_trigger$;
    END IF;
END$$;

    SELECT set_chunk_time_interval('tsdata.temperature_data', INTERVAL '1 day');

GRANT SELECT ON TABLE tsdata.temperature_data TO customer_role;
GRANT SELECT, INSERT ON TABLE tsdata.temperature_data TO eos_db_consumer;