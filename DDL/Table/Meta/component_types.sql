CREATE TABLE meta.component_types (
	component_type_id serial4 NOT NULL,
	code text NOT NULL,
	component_name text NOT NULL,
	group_type_id int4 NULL,
	has_location bool DEFAULT false NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT component_types__pkey PRIMARY KEY (component_type_id)
);