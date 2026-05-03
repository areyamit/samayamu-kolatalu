CREATE TABLE IF NOT EXISTS meta.group_levels (
	group_id int4 DEFAULT nextval('meta.group_group_id_seq'::regclass) NOT NULL,
	system_id int4 NOT NULL,
	parent_group_id int4 NOT NULL,
	level_num int4 NOT NULL,
	group_type_id int4 NOT NULL,
	group_instance_label text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT group_levels_pkey PRIMARY KEY (group_id),
	CONSTRAINT group_level_defines_group_type_fk FOREIGN KEY (group_type_id) REFERENCES meta.group_types(group_type_id),
	CONSTRAINT group_levels_contains_system_fk FOREIGN KEY (system_id) REFERENCES meta.systems(system_id)
);

GRANT SELECT ON TABLE meta.group_levels TO customer_role;
