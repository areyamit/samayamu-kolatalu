CREATE TABLE  IF NOT EXISTS tsdata.current_data (
		clock_time timestamptz NOT NULL,
	string_id int4 NOT NULL,
	sensor_location int4 NOT NULL,
	current01 numeric(4, 1) NULL,
	current02 numeric(4, 1) NULL,
	current03 numeric(4, 1) NULL,
	current04 numeric(4, 1) NULL,
	current05 numeric(4, 1) NULL,
	current06 numeric(4, 1) NULL,
	current07 numeric(4, 1) NULL,
	current08 numeric(4, 1) NULL,
	current09 numeric(4, 1) NULL,
	current10 numeric(4, 1) NULL,
	current11 numeric(4, 1) NULL,
	current12 numeric(4, 1) NULL,
	current13 numeric(4, 1) NULL,
	current14 numeric(4, 1) NULL,
	current15 numeric(4, 1) NULL,
	current16 numeric(4, 1) NULL,
	current17 numeric(4, 1) NULL,
	current18 numeric(4, 1) NULL,
	current19 numeric(4, 1) NULL,
	current20 numeric(4, 1) NULL,
	current21 numeric(4, 1) NULL,
	current22 numeric(4, 1) NULL,
	current23 numeric(4, 1) NULL,
	current24 numeric(4, 1) NULL,
	current25 numeric(4, 1) NULL,
	current26 numeric(4, 1) NULL,
	current27 numeric(4, 1) NULL,
	current28 numeric(4, 1) NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
	CONSTRAINT current_data_string_sensor_location_time_key UNIQUE (string_id, sensor_location, clock_time),
	CONSTRAINT string_describes_data_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON UPDATE CASCADE
);

SELECT create_hypertable('tsdata.current_data','clock_time', if_not_exists => TRUE);

CREATE INDEX  IF NOT EXISTS current_data_clock_time_idx ON tsdata.current_data USING btree (clock_time DESC);
CREATE INDEX  IF NOT EXISTS current_string_idx ON tsdata.current_data USING btree (string_id, sensor_location, clock_time DESC);
-- Table Triggers

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger trg
        JOIN pg_class cls ON trg.tgrelid = cls.oid
        JOIN pg_namespace nsp ON cls.relnamespace = nsp.oid
        WHERE trg.tgname = 'ts_cagg_invalidation_trigger' AND nsp.nspname = 'tsdata'
        AND cls.relname = 'current_data'

    ) THEN
        EXECUTE $create_trigger$
            CREATE TRIGGER ts_cagg_invalidation_trigger
            AFTER INSERT OR DELETE OR UPDATE ON tsdata.current_data
            FOR EACH ROW
            EXECUTE FUNCTION _timescaledb_functions.continuous_agg_invalidation_trigger();
        $create_trigger$;
    END IF;
END$$;

SELECT set_chunk_time_interval('tsdata.current_data', INTERVAL '1 day');

GRANT SELECT ON TABLE tsdata.current_data TO customer_role;
GRANT SELECT, INSERT ON TABLE tsdata.current_data TO eos_db_consumer;