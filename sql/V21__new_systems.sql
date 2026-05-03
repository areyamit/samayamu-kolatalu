BEGIN; --update systems
		

ALTER TABLE meta.systems
DROP COLUMN current_version_ind;

ALTER TABLE meta.systems
DROP COLUMN first_effective_ts;

ALTER TABLE meta.systems
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

COMMIT;


