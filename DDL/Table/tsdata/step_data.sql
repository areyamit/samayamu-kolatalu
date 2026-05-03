CREATE TABLE  IF NOT EXISTS tsdata.step_data (
	step_id int4 DEFAULT nextval('tsdata.step_step_id_seq'::regclass) NOT NULL,
	string_id int4 NOT NULL,
	clock_time timestamptz NOT NULL,
	step_type_id int4 NOT NULL,
	energy numeric(4, 1) NULL,
	capacity numeric(4, 1) NULL,
	power numeric(5, 2) NULL,
	duration numeric(7, 4) NULL,
	create_ts timestamptz NOT NULL,
	string_current float4 NULL,
	voltage float4 NULL,
	constraint step_data_string_time_key UNIQUE (string_id,  clock_time),
	CONSTRAINT step_type_defines_step_fk FOREIGN KEY (step_type_id) REFERENCES meta.step_types(step_type_id),
	CONSTRAINT string_scopes_step_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id)
);

SELECT create_hypertable('tsdata.step_data','clock_time', if_not_exists => TRUE);

CREATE INDEX  IF NOT EXISTS step_clock_time_idx ON tsdata.step_data USING btree (clock_time DESC);

-- Table Triggers

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger trg
        JOIN pg_class cls ON trg.tgrelid = cls.oid
        JOIN pg_namespace nsp ON cls.relnamespace = nsp.oid
        WHERE trg.tgname = 'ts_cagg_invalidation_trigger' AND nsp.nspname = 'tsdata'
        AND cls.relname = 'step_data'

    ) THEN
        EXECUTE $create_trigger$
            CREATE TRIGGER ts_cagg_invalidation_trigger
            AFTER INSERT OR DELETE OR UPDATE ON tsdata.step_data
            FOR EACH ROW
            EXECUTE FUNCTION _timescaledb_functions.continuous_agg_invalidation_trigger();
        $create_trigger$;
    END IF;
END$$;

SELECT set_chunk_time_interval('tsdata.step_data', INTERVAL '1 day');

GRANT SELECT, INSERT ON TABLE tsdata.step_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.step_data TO customer_role;