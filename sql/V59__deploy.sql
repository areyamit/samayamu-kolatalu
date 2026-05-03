-- GENERATED from release/V59.txt. Do not edit it manually.

-- >>> Data/V59_alter.sql
ALTER TABLE meta.users 
    ADD COLUMN IF NOT EXISTS granular_access INT NOT NULL DEFAULT 1;

ALTER TABLE meta.systems
    ADD COLUMN IF NOT EXISTS site_timezone text NOT NULL DEFAULT 'America/New_York',
    ADD COLUMN IF NOT EXISTS cycle_algo_id INT NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS daily_cycle_hour INT NOT NULL DEFAULT 4;

UPDATE meta.cycle_algo
    SET active=true
    WHERE cycle_algo_id=1;

UPDATE meta.cycle_algo
    SET active=false
    WHERE cycle_algo_id=2;