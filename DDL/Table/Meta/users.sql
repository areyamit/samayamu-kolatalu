CREATE TABLE IF NOT EXISTS meta.users (
	user_id int4 NOT NULL,
	user_role text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT user_pkey PRIMARY KEY (user_id),
	CONSTRAINT user_role_ukey UNIQUE (user_role)
);


GRANT SELECT ON TABLE meta.users TO customer_role;
