CREATE TABLE IF NOT EXISTS meta.group_types (
	group_type_id int4 DEFAULT nextval('meta.group_type_group_type_id_seq'::regclass) NOT NULL,
	group_name text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT group_name_ukey UNIQUE (group_name),
	CONSTRAINT group_type_pkey PRIMARY KEY (group_type_id)
);

GRANT SELECT ON TABLE meta.group_types TO customer_role;
