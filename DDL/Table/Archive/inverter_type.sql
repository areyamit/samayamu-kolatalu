CREATE TABLE meta.inverter_type (
	inverter_type_id serial4 NOT NULL,
	manufacturer text NULL,
	"comments" text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT inverter_type_pkey PRIMARY KEY (inverter_type_id)
);
