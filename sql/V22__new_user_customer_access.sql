BEGIN; --updating user_customer_access table

-- 1️ Rename the column
ALTER TABLE meta.user_customer_access
RENAME COLUMN first_effective_ts TO create_dt;

-- 2️ Change its type to date (extract date part)
ALTER TABLE meta.user_customer_access
ALTER COLUMN create_dt TYPE date
USING create_dt::date;

-- 2️b Enforce NOT NULL constraint
ALTER TABLE meta.user_customer_access
ALTER COLUMN create_dt SET NOT NULL;

-- 3️ Add the new column
ALTER TABLE meta.user_customer_access
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

-- 4️ Drop the column you no longer want
ALTER TABLE meta.user_customer_access
DROP COLUMN current_version_ind;

COMMIT;



