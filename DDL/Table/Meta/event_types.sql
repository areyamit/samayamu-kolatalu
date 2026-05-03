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