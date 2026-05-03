CREATE TABLE IF NOT EXISTS meta.customers (
	customer_id int4 DEFAULT nextval('meta.customer_customer_id_seq'::regclass) NOT NULL,
	short_name text NOT NULL,
	customer_name text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	create_dt date NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	customer_type text NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT customer_name_ukey UNIQUE (customer_name, last_effective_ts),
	CONSTRAINT customer_pkey PRIMARY KEY (customer_id),
	CONSTRAINT short_name_ukey UNIQUE (short_name, last_effective_ts)
);

GRANT SELECT ON TABLE meta.customers TO customer_role;
