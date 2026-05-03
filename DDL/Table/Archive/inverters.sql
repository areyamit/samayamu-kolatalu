CREATE TABLE meta.inverters (
	inverter_id int4 DEFAULT nextval('meta.inverter_inverter_id_seq'::regclass) NOT NULL,
	inverter_num int4 NOT NULL,
	system_id int4 NOT NULL,
	inverter_type_id int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT inverter_pkey PRIMARY KEY (inverter_id),
	CONSTRAINT inverter_system_id_inverter_num_key UNIQUE (system_id, inverter_num),
	CONSTRAINT inverter_contains_system_fk FOREIGN KEY (system_id) REFERENCES meta.systems(system_id),
	CONSTRAINT inverter_type_describes_inverter_fk FOREIGN KEY (inverter_type_id) REFERENCES meta.inverter_type(inverter_type_id)
);
