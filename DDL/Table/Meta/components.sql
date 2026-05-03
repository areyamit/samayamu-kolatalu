CREATE TABLE meta.components (
	component_id serial4 NOT NULL,
	component_name text NOT NULL,
	component_serial_number int4 NOT NULL,
	component_type_id int4 NOT NULL,
	code text NOT NULL,
	hostname text NULL,
	ip_address text NULL,
	"location" text NULL,
	provider text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT components_pkey PRIMARY KEY (component_id)
);