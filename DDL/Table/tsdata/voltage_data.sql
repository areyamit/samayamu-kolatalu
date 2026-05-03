CREATE TABLE  IF NOT EXISTS tsdata.voltage_data (
	clock_time timestamptz NOT NULL,
	string_id int4 NOT NULL,
	sensor_location int4 not NULL,
	string_current numeric(6, 2) NULL,
	voltage01 numeric(6, 2) NULL,
	voltage02 numeric(6, 2) NULL,
	voltage03 numeric(6, 2) NULL,
	voltage04 numeric(6, 2) NULL,
	voltage05 numeric(6, 2) NULL,
	voltage06 numeric(6, 2) NULL,
	voltage07 numeric(6, 2) NULL,
	voltage08 numeric(6, 2) NULL,
	voltage09 numeric(6, 2) NULL,
	voltage10 numeric(6, 2) NULL,
	voltage11 numeric(6, 2) NULL,
	voltage12 numeric(6, 2) NULL,
	voltage13 numeric(6, 2) NULL,
	voltage14 numeric(6, 2) NULL,
	voltage15 numeric(6, 2) NULL,
	voltage16 numeric(6, 2) NULL,
	voltage17 numeric(6, 2) NULL,
	voltage18 numeric(6, 2) NULL,
	voltage19 numeric(6, 2) NULL,
	voltage20 numeric(6, 2) NULL,
	voltage21 numeric(6, 2) NULL,
	voltage22 numeric(6, 2) NULL,
	voltage23 numeric(6, 2) NULL,
	voltage24 numeric(6, 2) NULL,
	voltage25 numeric(6, 2) NULL,
	voltage26 numeric(6, 2) NULL,
	voltage27 numeric(6, 2) NULL,
	voltage28 numeric(6, 2) NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
	string_voltage numeric(6, 2) NULL,
	bus_voltage numeric(6, 2) NULL,
	CONSTRAINT voltage_data_string_sensor_location_time_key UNIQUE (string_id, sensor_location, clock_time),
	CONSTRAINT string_describes_data_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON DELETE CASCADE ON UPDATE CASCADE
);
SELECT create_hypertable('tsdata.voltage_data','clock_time', if_not_exists => TRUE);

CREATE INDEX  IF NOT EXISTS core_string_idx ON tsdata.voltage_data USING btree (string_id, sensor_location, clock_time DESC);
CREATE INDEX  IF NOT EXISTS voltage_data_clock_time_idx ON tsdata.voltage_data USING btree (clock_time DESC);

-- Table Triggers

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger trg
        JOIN pg_class cls ON trg.tgrelid = cls.oid
        JOIN pg_namespace nsp ON cls.relnamespace = nsp.oid
        WHERE trg.tgname = 'ts_cagg_invalidation_trigger' AND nsp.nspname = 'tsdata'
        AND cls.relname = 'voltage_data'

    ) THEN
        EXECUTE $create_trigger$
            CREATE TRIGGER ts_cagg_invalidation_trigger
            AFTER INSERT OR DELETE OR UPDATE ON tsdata.voltage_data
            FOR EACH ROW
            EXECUTE FUNCTION _timescaledb_functions.continuous_agg_invalidation_trigger();
        $create_trigger$;
    END IF;
END$$;

SELECT set_chunk_time_interval('tsdata.voltage_data', INTERVAL '1 day');

GRANT SELECT ON TABLE tsdata.voltage_data TO customer_role;
GRANT SELECT, INSERT ON TABLE tsdata.voltage_data TO eos_db_consumer;