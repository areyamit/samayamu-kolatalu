DROP TABLE IF EXISTS  tsdata.string_cycle;

-- ============================================================================
-- tsdata.string_cycle Table
-- Stores cycle info/stats for strings
-- ============================================================================
CREATE TABLE IF NOT EXISTS tsdata.string_cycle (
    cycle_id INTEGER NOT NULL,
    string_id INTEGER NOT NULL,

    -- Charging and Discharging data
    energy_charged NUMERIC(10, 2) DEFAULT 0,
    energy_discharged NUMERIC(10, 2) DEFAULT 0,
    plateau_energy_charged NUMERIC(10, 2) NULL,
    plateau_energy_discharged NUMERIC(10, 2) NULL,
    avg_charging_duration_hours NUMERIC(7, 4) DEFAULT 0,
    avg_discharging_duration_hours NUMERIC(7, 4) DEFAULT 0,

    -- Efficiency metrics
    efficiency NUMERIC(8, 4),  -- Percentage
    plateau_energy_efficiency NUMERIC(8, 4) NULL,  -- Percentage

    -- SOC begin and end
    start_avg_soc NUMERIC(4, 1) NULL,
    end_avg_soc NUMERIC(4, 1) NULL,

    -- Metadata
    create_ts TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
	CONSTRAINT system_cycle_describes_cycle_id_fk FOREIGN KEY (cycle_id) REFERENCES tsdata.system_cycle(cycle_id) ON DELETE CASCADE ON UPDATE CASCADE,
	CONSTRAINT strings_describes_string_id_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON DELETE CASCADE ON UPDATE CASCADE    
);

GRANT SELECT ON TABLE tsdata.string_cycle TO customer_role;
GRANT SELECT, INSERT, UPDATE ON TABLE tsdata.string_cycle TO eos_db_consumer;

CREATE INDEX idx_string_cycle_cycle_string ON tsdata.string_cycle(cycle_id, string_id);
