BEGIN; --update group levels 


ALTER TABLE meta.group_levels
DROP COLUMN current_version_ind;

ALTER TABLE meta.group_levels
DROP COLUMN first_effective_ts;

ALTER TABLE meta.group_levels
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

COMMIT;
