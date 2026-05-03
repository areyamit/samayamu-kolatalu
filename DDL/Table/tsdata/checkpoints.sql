CREATE TABLE IF NOT EXISTS tsdata.checkpoints (
	shard_id varchar(100) NOT NULL,
	last_sequence_number varchar(100) NOT NULL,
	last_sequence_number_timestamp timestamp NOT NULL,
	CONSTRAINT checkpoints_pkey PRIMARY KEY (shard_id)
);

GRANT SELECT, UPDATE, INSERT ON TABLE tsdata.checkpoints TO eos_db_consumer;