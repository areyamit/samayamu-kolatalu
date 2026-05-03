
CREATE TABLE IF NOT EXISTS meta.step_types (
	step_type_id int4 NOT NULL,
	description text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT step_types_pkey PRIMARY KEY (step_type_id)
);

GRANT SELECT ON TABLE meta.step_types TO customer_role;
