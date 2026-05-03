CREATE TABLE meta.component_system_assignment (
	assignment_id serial4 NOT NULL,
	component_id int4 NOT NULL,
	system_id int4 NOT NULL,
	group_id int4 NULL,
	user_updated text NOT NULL,
	reason_updated text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT component_system_assignment_pkey PRIMARY KEY (assignment_id)
);