 ALTER TABLE tsdata.system_cycle 
  ALTER COLUMN avg_charging_duration_hours TYPE numeric(8,4),
  ALTER COLUMN avg_discharging_duration_hours TYPE numeric(8,4),
  ALTER COLUMN total_charge_duration TYPE numeric(8,4),
  ALTER COLUMN total_discharge_duration TYPE numeric(8,4);

UPDATE tsdata.string_cycle
SET plateau_energy_charged=null, plateau_energy_discharged=null, plateau_energy_efficiency=null
WHERE cycle_id > 0;

UPDATE tsdata.system_cycle
SET plateau_energy_charged=null, plateau_energy_discharged=null, plateau_energy_efficiency=null
WHERE cycle_id > 0;


