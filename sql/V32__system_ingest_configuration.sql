CREATE TABLE IF NOT EXISTS meta.system_ingest_configuration (
	system_id int4 NOT NULL,
	ingest_type int4 NOT NULL,
	s3_bucket_name varchar(250) NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT system_ingest_configuration_pkey PRIMARY KEY (system_id)
);
