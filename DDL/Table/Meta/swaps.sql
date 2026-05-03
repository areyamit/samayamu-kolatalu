CREATE TABLE meta.swaps (
	swap_id int4 DEFAULT nextval('meta.swap_swap_id_seq1'::regclass) NOT NULL,
	string_id int4 NOT NULL,
	clock_time timestamptz NOT NULL,
	battery text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT system42_swap_pkey PRIMARY KEY (swap_id),
	CONSTRAINT string_scopes_swap_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id)
);
