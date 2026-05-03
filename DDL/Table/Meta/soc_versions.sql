CREATE TABLE IF NOT EXISTS meta.soc_versions (
	soc_version_id int4 DEFAULT nextval('meta.soc_version_id_seq'::regclass) NOT NULL,
	version_name text NOT NULL,
	comment_desc text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT soc_version_pkey PRIMARY KEY (soc_version_id)
);

GRANT SELECT ON TABLE meta.soc_versions TO customer_role;
