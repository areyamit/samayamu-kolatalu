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
	site_id varchar(20) NULL,
	country varchar(3) NULL,
	state varchar(3) NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT system_name_ukey UNIQUE (system_name, last_effective_ts),
	CONSTRAINT systems_pkey PRIMARY KEY (system_id),
	CONSTRAINT systems_system_id_customer_id_key UNIQUE (system_id, customer_id),
	CONSTRAINT customer_id_contains_customer_fk FOREIGN KEY (customer_id) REFERENCES meta.customers(customer_id)
);


GRANT SELECT ON TABLE meta.systems TO customer_role;
