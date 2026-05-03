BEGIN; --update users table
		

ALTER TABLE meta.users
DROP COLUMN current_version_ind;

ALTER TABLE meta.users
DROP COLUMN first_effective_ts;

ALTER TABLE meta.users
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

COMMIT;


