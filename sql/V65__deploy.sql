-- GENERATED from release/V65.txt. Do not edit it manually.

-- >>> Data/cycle_alter.sql
ALTER TABLE tsdata.string_cycle
ADD COLUMN total_charge_duration numeric(7,4),
ADD COLUMN total_discharge_duration numeric(7,4);

ALTER TABLE tsdata.system_cycle
ADD COLUMN total_charge_duration numeric(7,4),
ADD COLUMN total_discharge_duration numeric(7,4);
-- >>> DDL/Table/Meta/user_profiles.sql
CREATE TABLE meta.user_profiles (
	email text NOT NULL,
	lookup_key text NOT NULL,
	lookup_value text NOT NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	update_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT user_profiles_pkey PRIMARY KEY (email, lookup_key)
);

GRANT SELECT ON TABLE meta.user_profiles TO customer_role;
GRANT SELECT, INSERT, UPDATE ON TABLE meta.user_profiles TO eos_eula_user;