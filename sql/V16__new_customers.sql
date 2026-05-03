drop view meta.vw_system cascade;

drop view meta.vw_customer cascade;



BEGIN; --update customer  

-- 1 Rename the column
ALTER TABLE meta.customers
RENAME COLUMN first_effective_ts TO create_dt;

-- 2️ Change its type to date (extract date part)
ALTER TABLE meta.customers
ALTER COLUMN create_dt TYPE date
USING create_dt::date;

-- 2b Enforce NOT NULL constraint
ALTER TABLE meta.customers
ALTER COLUMN create_dt SET NOT NULL;

-- 3 Add the new column
ALTER TABLE meta.customers
ADD COLUMN insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP;

-- 4 Drop the column you no longer want
ALTER TABLE meta.customers
DROP COLUMN current_version_ind;

COMMIT;