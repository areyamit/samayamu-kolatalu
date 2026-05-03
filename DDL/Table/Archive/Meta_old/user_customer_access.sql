CREATE TABLE IF NOT EXISTS meta.user_customer_access (
	user_id int4 NOT NULL,
	customer_id int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT access_pkey PRIMARY KEY (user_id, customer_id),
	CONSTRAINT access_contains_customer_fk FOREIGN KEY (customer_id) REFERENCES meta.customers(customer_id),
	CONSTRAINT access_contains_user_fk FOREIGN KEY (user_id) REFERENCES meta.users(user_id)
);

GRANT SELECT ON TABLE meta.user_customer_access TO customer_role;
