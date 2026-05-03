CREATE SEQUENCE IF NOT EXISTS meta.customer_customer_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE meta.user_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE IF NOT EXISTS meta.system_system_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE IF NOT EXISTS meta.group_group_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE IF NOT EXISTS meta.group_type_group_type_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE IF NOT EXISTS meta.string_string_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE IF NOT EXISTS meta.soh_component_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE IF NOT EXISTS meta.soc_version_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;


CREATE TABLE IF NOT EXISTS meta.customers (
	customer_id int4 DEFAULT nextval('meta.customer_customer_id_seq'::regclass) NOT NULL,
	short_name text NOT NULL,
	customer_name text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	customer_type text NULL,
	CONSTRAINT customer_name_ukey UNIQUE (customer_name),
	CONSTRAINT customer_pkey PRIMARY KEY (customer_id),
	CONSTRAINT short_name_ukey UNIQUE (short_name)
);

GRANT SELECT ON TABLE meta.customers TO customer_role;

CREATE TABLE IF NOT EXISTS meta.users (
	user_id int4 default nextval('meta.user_id_seq'::regclass) NOT NULL,
	user_role text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT user_pkey PRIMARY KEY (user_id),
	CONSTRAINT user_role_ukey UNIQUE (user_role)
);


GRANT SELECT ON TABLE meta.users TO customer_role;

CREATE TABLE IF NOT EXISTS meta.user_customer_access (
	user_id int4 NOT NULL,
	customer_id int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT access_pkey PRIMARY KEY (user_id, customer_id),
	CONSTRAINT access_contains_customer_fk FOREIGN KEY (customer_id) REFERENCES meta.customers(customer_id),
	CONSTRAINT access_contains_user_fk FOREIGN KEY (user_id) REFERENCES meta.users(user_id)
);

GRANT SELECT ON TABLE meta.user_customer_access TO customer_role;

CREATE TABLE IF NOT EXISTS meta.systems (
	system_id int4 DEFAULT nextval('meta.system_system_id_seq'::regclass) NOT NULL,
	system_name text NOT NULL,
	description text NULL,
	geo_loc_lat float8 NULL,
	geo_loc_long float8 NULL,
	commission_date date NOT NULL,
	customer_id int4 NOT NULL,
	nameplate_energy numeric(8, 2) NOT NULL,
	max_level_num int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT system_name_ukey UNIQUE (system_name),
	CONSTRAINT systems_pkey PRIMARY KEY (system_id),
	CONSTRAINT systems_system_id_customer_id_key UNIQUE (system_id, customer_id),
	CONSTRAINT customer_id_contains_customer_fk FOREIGN KEY (customer_id) REFERENCES meta.customers(customer_id)
);


GRANT SELECT ON TABLE meta.systems TO customer_role;

CREATE TABLE IF NOT EXISTS meta.group_types (
	group_type_id int4 DEFAULT nextval('meta.group_type_group_type_id_seq'::regclass) NOT NULL,
	group_name text NOT NULL,
	comments_desc text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT group_name_ukey UNIQUE (group_name),
	CONSTRAINT group_type_pkey PRIMARY KEY (group_type_id)
);

GRANT SELECT ON TABLE meta.group_types TO customer_role;

CREATE TABLE IF NOT EXISTS meta.group_levels (
	group_id int4 DEFAULT nextval('meta.group_group_id_seq'::regclass) NOT NULL,
	system_id int4 NOT NULL,
	parent_group_id int4 NOT NULL,
	level_num int4 NOT NULL,
	group_type_id int4 NOT NULL,
	group_instance_label text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT group_levels_pkey PRIMARY KEY (group_id),
	CONSTRAINT group_level_defines_group_type_fk FOREIGN KEY (group_type_id) REFERENCES meta.group_types(group_type_id),
	CONSTRAINT group_levels_contains_system_fk FOREIGN KEY (system_id) REFERENCES meta.systems(system_id)
);

GRANT SELECT ON TABLE meta.group_levels TO customer_role;

CREATE TABLE IF NOT EXISTS meta.strings (
	string_id int4 DEFAULT nextval('meta.string_string_id_seq'::regclass) NOT NULL,
	string_num int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	group_id int4 NOT NULL,
	system_id int4 NOT NULL,
	CONSTRAINT string_pkey PRIMARY KEY (string_id),
	CONSTRAINT strings_contains_group_fk FOREIGN KEY (group_id) REFERENCES meta.group_levels(group_id),
	CONSTRAINT strings_contains_system_fk FOREIGN KEY (system_id) REFERENCES meta.systems(system_id)
);

GRANT SELECT ON TABLE meta.strings TO customer_role;

CREATE TABLE IF NOT EXISTS meta.event_types (
	event_type_id int4 NOT NULL,
	description text NOT NULL,
	severity int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT check_severity_levels CHECK ((severity = ANY (ARRAY[0, 1, 2, 3]))),
	CONSTRAINT event_type_pkey PRIMARY KEY (event_type_id)
);

GRANT SELECT ON TABLE meta.event_types TO customer_role;

CREATE TABLE IF NOT EXISTS meta.step_types (
	step_type_id int4 NOT NULL,
	description text NOT NULL,
	comments_desc text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT step_types_pkey PRIMARY KEY (step_type_id)
);

GRANT SELECT ON TABLE meta.step_types TO customer_role;

CREATE TABLE IF NOT EXISTS meta.soc_versions (
	soc_version_id int4 DEFAULT nextval('meta.soc_version_id_seq'::regclass) NOT NULL,
	version_name text NOT NULL,
	comment_desc text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT soc_version_pkey PRIMARY KEY (soc_version_id)
);

GRANT SELECT ON TABLE meta.soc_versions TO customer_role;

CREATE OR REPLACE VIEW meta.vw_customer
AS SELECT cust.customer_id,
    cust.short_name,
    cust.customer_name,
    cust.logical_delete_ind,
    cust.current_version_ind,
    cust.first_effective_ts,
    cust.last_effective_ts
   FROM meta.customers cust
     JOIN meta.user_customer_access uca ON cust.customer_id = uca.customer_id
     JOIN meta.users usr ON uca.user_id = usr.user_id
    WHERE usr.user_role = CURRENT_USER AND cust.logical_delete_ind = false AND cust.current_version_ind = true;

GRANT SELECT ON TABLE  meta.vw_customer TO customer_role;

CREATE OR REPLACE VIEW meta.vw_system
AS SELECT cust.customer_name,
    cust.short_name AS cust_short_name,
    sys.customer_id,
    CURRENT_USER AS "current_user",
    sys.system_id,
    sys.system_name,
    sys.description,
    sys.geo_loc_lat AS location_lat,
    sys.geo_loc_long AS location_long,
    sys.commission_date,
    sys.max_level_num,
    sys.logical_delete_ind,
    sys.current_version_ind,
    sys.first_effective_ts,
    sys.last_effective_ts,
    sys.nameplate_energy
   FROM meta.systems sys
     JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
  WHERE sys.logical_delete_ind = false AND sys.current_version_ind = true;

 GRANT SELECT ON TABLE  meta.vw_system TO customer_role;

 CREATE OR REPLACE VIEW meta.vw_string
AS SELECT s.string_id,
    s.string_num,
    s.logical_delete_ind,
    s.current_version_ind,
    s.first_effective_ts,
    s.last_effective_ts,
    s.group_id,
    s.system_id
   FROM meta.strings s
     JOIN meta.vw_system sys ON s.system_id = sys.system_id
    WHERE s.logical_delete_ind = false AND s.current_version_ind = true;

GRANT SELECT ON TABLE  meta.vw_string TO customer_role;

---- TSDATA Tables---
CREATE TABLE IF NOT EXISTS tsdata.checkpoints (shard_id varchar(100) NOT NULL,
last_sequence_number varchar(100) NOT NULL,
last_sequence_number_timestamp timestamp NOT NULL,
CONSTRAINT checkpoints_pkey PRIMARY KEY (shard_id));

GRANT SELECT, UPDATE, INSERT ON TABLE tsdata.checkpoints TO eos_db_consumer;



CREATE SEQUENCE IF NOT EXISTS tsdata.event_event_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;
GRANT USAGE ON SEQUENCE tsdata.event_event_id_seq to eos_db_consumer;


CREATE SEQUENCE IF NOT EXISTS tsdata.step_step_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;
GRANT USAGE ON SEQUENCE tsdata.step_step_id_seq to eos_db_consumer;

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
SELECT set_chunk_time_interval('tsdata.current_data', INTERVAL '1 day');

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


GRANT SELECT ON TABLE tsdata.current_data TO customer_role;
GRANT SELECT, INSERT ON TABLE tsdata.current_data TO eos_db_consumer;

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
SELECT set_chunk_time_interval('tsdata.soc_data', INTERVAL '1 day');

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


GRANT SELECT, INSERT ON TABLE tsdata.soc_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.soc_data TO customer_role;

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
SELECT create_hypertable('tsdata.temperature_data','clock_time', if_not_exists => TRUE);
SELECT set_chunk_time_interval('tsdata.temperature_data', INTERVAL '1 day');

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


GRANT SELECT ON TABLE tsdata.temperature_data TO customer_role;
GRANT SELECT, INSERT ON TABLE tsdata.temperature_data TO eos_db_consumer;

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
SELECT set_chunk_time_interval('tsdata.voltage_data', INTERVAL '1 day');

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


GRANT SELECT ON TABLE tsdata.voltage_data TO customer_role;
GRANT SELECT, INSERT ON TABLE tsdata.voltage_data TO eos_db_consumer;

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
SELECT set_chunk_time_interval('tsdata.event_data', INTERVAL '1 day');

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


GRANT SELECT, INSERT ON TABLE tsdata.event_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.event_data TO customer_role;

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
SELECT set_chunk_time_interval('tsdata.step_data', INTERVAL '1 day');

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


GRANT SELECT, INSERT ON TABLE tsdata.step_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.step_data TO customer_role;
