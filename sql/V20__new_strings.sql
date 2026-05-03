BEGIN; --update strings
		

ALTER TABLE meta.strings
DROP COLUMN current_version_ind;

ALTER TABLE meta.strings
DROP COLUMN first_effective_ts;

ALTER TABLE meta.strings
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

COMMIT;

