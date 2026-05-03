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
