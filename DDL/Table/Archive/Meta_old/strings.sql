CREATE TABLE IF NOT EXISTS meta.strings (
	string_id int4 DEFAULT nextval('meta.string_string_id_seq'::regclass) NOT NULL,
	string_num int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	group_id int4 NOT NULL,
	system_id int4 NOT NULL,
	CONSTRAINT string_pkey PRIMARY KEY (string_id),
	CONSTRAINT strings_contains_group_fk FOREIGN KEY (group_id) REFERENCES meta.group_levels(group_id),
	CONSTRAINT strings_contains_system_fk FOREIGN KEY (system_id) REFERENCES meta.systems(system_id)
);

GRANT SELECT ON TABLE meta.strings TO customer_role;
