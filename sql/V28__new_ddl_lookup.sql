-- meta.lookup definition

-- Drop table

-- DROP TABLE meta.lookup;

CREATE TABLE meta.lookup (
	lookup_id serial4 NOT NULL,
	lookup_type text NOT NULL,
	lookup_key text NOT NULL,
	lookup_value text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL
);