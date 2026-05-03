CREATE TABLE IF NOT EXISTS meta.file_ingest_tracker (
	system_id int4 NOT NULL,
	data_clock_date date NOT NULL,
	file_name varchar(60) NOT NULL,
	ingestion_stats text NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT file_ingest_tracker_pkey PRIMARY KEY (system_id, data_clock_date)
);
