CCREATE TABLE meta.soh_versions (
	soh_version_id int4 DEFAULT nextval('meta.soh_version_id_seq'::regclass) NOT NULL,
	version_name text NOT NULL,
	comment_desc text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT soh_version_pkey PRIMARY KEY (soh_version_id)
);
