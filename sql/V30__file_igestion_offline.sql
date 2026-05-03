DO $$
	BEGIN
		IF NOT EXISTS(select 1 as existing from meta.lookup where lookup_type='INGEST_TYPE') THEN
			INSERT INTO meta.lookup
			(lookup_id, lookup_type, lookup_key, lookup_value, logical_delete_ind, last_effective_ts, insert_ts)
			VALUES(nextval('meta.lookup_lookup_id_seq'::regclass), 'INGEST_TYPE', 'KINESIS' , '1', false, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP);

			INSERT INTO meta.lookup
			(lookup_id, lookup_type, lookup_key, lookup_value, logical_delete_ind, last_effective_ts, insert_ts)
			VALUES(nextval('meta.lookup_lookup_id_seq'::regclass), 'INGEST_TYPE', 'FILE' , '2', false, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP);

        END IF;
	END; 
$$
