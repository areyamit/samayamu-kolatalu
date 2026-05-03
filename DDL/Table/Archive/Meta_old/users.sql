CREATE TABLE IF NOT EXISTS meta.users (
	user_id int4 default nextval('meta.users_user_id_seq'::regclass) NOT NULL,
	user_role text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT user_pkey PRIMARY KEY (user_id),
	CONSTRAINT user_role_ukey UNIQUE (user_role)
);


GRANT SELECT ON TABLE meta.users TO customer_role;
