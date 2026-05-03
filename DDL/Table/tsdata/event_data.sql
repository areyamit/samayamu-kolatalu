CREATE TABLE  IF NOT EXISTS  tsdata.event_data (
	event_id int4 DEFAULT nextval('tsdata.event_event_id_seq'::regclass) NOT NULL,
	string_id int4 NOT NULL,
	event_type_id int4 NOT NULL,
	clock_time timestamptz NOT NULL,
	new_value int4 NOT NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
	constraint event_data_string_time_key UNIQUE (string_id,  clock_time),
	CONSTRAINT event_type_defines_event_fk FOREIGN KEY (event_type_id) REFERENCES meta.event_types(event_type_id) ON UPDATE CASCADE,
	CONSTRAINT string_scopes_step_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON DELETE CASCADE ON UPDATE CASCADE
);
SELECT create_hypertable('tsdata.event_data','clock_time', if_not_exists => TRUE);

CREATE INDEX  IF NOT EXISTS   event_clock_time_idx ON tsdata.event_data USING btree (clock_time DESC);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger trg
        JOIN pg_class cls ON trg.tgrelid = cls.oid
        JOIN pg_namespace nsp ON cls.relnamespace = nsp.oid
        WHERE trg.tgname = 'ts_cagg_invalidation_trigger' AND nsp.nspname = 'tsdata'
        AND cls.relname = 'event_data'

    ) THEN
        EXECUTE $create_trigger$
            CREATE TRIGGER ts_cagg_invalidation_trigger
            AFTER INSERT OR DELETE OR UPDATE ON tsdata.event_data
            FOR EACH ROW
            EXECUTE FUNCTION _timescaledb_functions.continuous_agg_invalidation_trigger();
        $create_trigger$;
    END IF;
END$$;

SELECT set_chunk_time_interval('tsdata.event_data', INTERVAL '1 day');

GRANT SELECT, INSERT ON TABLE tsdata.event_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.event_data TO customer_role;