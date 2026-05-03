ALTER TABLE tsdata.string_cycle
ADD COLUMN total_charge_duration numeric(7,4),
ADD COLUMN total_discharge_duration numeric(7,4);

ALTER TABLE tsdata.system_cycle
ADD COLUMN total_charge_duration numeric(7,4),
ADD COLUMN total_discharge_duration numeric(7,4);