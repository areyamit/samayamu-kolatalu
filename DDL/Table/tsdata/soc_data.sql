CREATE TABLE  IF NOT EXISTS tsdata.soc_data (
	clock_time timestamptz NOT NULL,
	string_id int4 NOT NULL,
	sensor_location int4 NOT NULL,
	soc01 numeric(4, 1) NULL,
	soc02 numeric(4, 1) NULL,
	soc03 numeric(4, 1) NULL,
	soc04 numeric(4, 1) NULL,
	soc05 numeric(4, 1) NULL,
	soc06 numeric(4, 1) NULL,
	soc07 numeric(4, 1) NULL,
	soc08 numeric(4, 1) NULL,
	soc09 numeric(4, 1) NULL,
	soc10 numeric(4, 1) NULL,
	soc11 numeric(4, 1) NULL,
	soc12 numeric(4, 1) NULL,
	soc13 numeric(4, 1) NULL,
	soc14 numeric(4, 1) NULL,
	soc15 numeric(4, 1) NULL,
	soc16 numeric(4, 1) NULL,
	soc17 numeric(4, 1) NULL,
	soc18 numeric(4, 1) NULL,
	soc19 numeric(4, 1) NULL,
	soc20 numeric(4, 1) NULL,
	soc21 numeric(4, 1) NULL,
	soc22 numeric(4, 1) NULL,
	soc23 numeric(4, 1) NULL,
	soc24 numeric(4, 1) NULL,
	soc25 numeric(4, 1) NULL,
	soc26 numeric(4, 1) NULL,
	soc27 numeric(4, 1) NULL,
	soc28 numeric(4, 1) NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
	soc_version_id int4 NULL,
	CONSTRAINT soc_contains_version_id_fk FOREIGN KEY (soc_version_id) REFERENCES meta.soc_versions(soc_version_id) ON DELETE CASCADE ON UPDATE CASCADE,
	CONSTRAINT soc_data_string_sensor_location_time_key UNIQUE (string_id, sensor_location, clock_time),
	CONSTRAINT string_describes_data_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON DELETE CASCADE ON UPDATE CASCADE
);

SELECT create_hypertable('tsdata.soc_data','clock_time', if_not_exists => TRUE);

CREATE INDEX  IF NOT EXISTS soc_data_clock_time_idx ON tsdata.soc_data USING btree (clock_time DESC);
CREATE INDEX  IF NOT EXISTS soc_string_idx ON tsdata.soc_data USING btree (string_id, sensor_location, clock_time DESC);

-- Table Triggers

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger trg
        JOIN pg_class cls ON trg.tgrelid = cls.oid
        JOIN pg_namespace nsp ON cls.relnamespace = nsp.oid
        WHERE trg.tgname = 'ts_cagg_invalidation_trigger' AND nsp.nspname = 'tsdata'
        AND cls.relname = 'soc_data'

    ) THEN
        EXECUTE $create_trigger$
            CREATE TRIGGER ts_cagg_invalidation_trigger
            AFTER INSERT OR DELETE OR UPDATE ON tsdata.soc_data
            FOR EACH ROW
            EXECUTE FUNCTION _timescaledb_functions.continuous_agg_invalidation_trigger();
        $create_trigger$;
    END IF;
END$$;

SELECT set_chunk_time_interval('tsdata.soc_data', INTERVAL '1 day');

GRANT SELECT, INSERT ON TABLE tsdata.soc_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.soc_data TO customer_role;