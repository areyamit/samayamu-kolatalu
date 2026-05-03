BEGIN; --update group types
	
	
ALTER TABLE meta.group_types
DROP COLUMN comments_desc;


ALTER TABLE meta.group_types
DROP COLUMN current_version_ind;

ALTER TABLE meta.group_types
DROP COLUMN first_effective_ts;

ALTER TABLE meta.group_types
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

COMMIT;