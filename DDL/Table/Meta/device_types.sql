CREATE TABLE meta.device_types (
	device_type_id serial4 NOT NULL,
	code text NOT NULL,
	device_name text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT device_type__pkey PRIMARY KEY (device_type_id)
);