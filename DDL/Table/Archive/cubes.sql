CREATE TABLE meta.cubes (
	cube_id int4 DEFAULT nextval('meta.cube_cube_id_seq'::regclass) NOT NULL,
	cube_num int4 NOT NULL,
	block_id int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	cube_architecture_version text NULL,
	CONSTRAINT cube_block_id_cube_num_key UNIQUE (block_id, cube_num),
	CONSTRAINT cube_pkey PRIMARY KEY (cube_id),
	CONSTRAINT block_contains_cube_fk FOREIGN KEY (block_id) REFERENCES meta.blocks(block_id)
);
