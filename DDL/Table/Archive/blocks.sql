CREATE TABLE meta.blocks (
	block_id int4 DEFAULT nextval('meta.block_block_id_seq'::regclass) NOT NULL,
	block_num int4 NOT NULL,
	inverter_id int4 NOT NULL,
	block_controller_serial text NULL,
	firmware_version_id int4 NOT NULL,
	soc_version_id int4 NOT NULL,
	soh_version_id int4 NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	first_effective_ts timestamptz NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-30 23:00:00-06'::timestamp with time zone NOT NULL,
	CONSTRAINT block_inverter_id_block_num_key UNIQUE (inverter_id, block_num),
	CONSTRAINT block_pkey PRIMARY KEY (block_id),
	CONSTRAINT block_contains_firmware_version_fk FOREIGN KEY (firmware_version_id) REFERENCES meta.firmware_version(firmware_version_id),
	CONSTRAINT block_contains_inverter_fk FOREIGN KEY (inverter_id) REFERENCES meta.inverters(inverter_id),
	CONSTRAINT block_contains_soc_version_fk FOREIGN KEY (soc_version_id) REFERENCES meta.soc_version(soc_version_id),
	CONSTRAINT block_contains_soh_version_fk FOREIGN KEY (soh_version_id) REFERENCES meta.soh_version(soh_version_id)
);
