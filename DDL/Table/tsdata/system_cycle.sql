DROP TABLE IF EXISTS tsdata.system_cycle;

-- ============================================================================
-- tsdata.system_cycle Table
-- Stores cycle data for systems
-- ============================================================================
CREATE TABLE IF NOT EXISTS tsdata.system_cycle (
    cycle_id BIGSERIAL PRIMARY KEY,
    system_id INTEGER NOT NULL,
    system_cycle_count INTEGER NOT NULL DEFAULT 1,
    algo_id INTEGER NOT NULL,

    -- Cycle timing
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    
    -- Charging and Discharging data
    energy_charged NUMERIC(10, 2) DEFAULT 0,
    energy_discharged NUMERIC(10, 2) DEFAULT 0,
    plateau_energy_charged NUMERIC(10, 2) NULL,
    plateau_energy_discharged NUMERIC(10, 2) NULL,
    avg_charging_duration_hours NUMERIC(7, 4),
    avg_discharging_duration_hours NUMERIC(7, 4),
    
    -- Efficiency metrics
    efficiency NUMERIC(8, 4),  -- Percentage
    plateau_energy_efficiency NUMERIC(8, 4) NULL,  -- Percentage

    -- SOC begin and end
    start_avg_soc NUMERIC(4, 1) NULL,
    end_avg_soc NUMERIC(4, 1) NULL,

    -- String context
    string_count INTEGER NOT NULL,

    -- Flag to indicate cycle is done
    completed bool DEFAULT false NOT NULL,

    -- Metadata
    create_ts TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    update_ts TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
	CONSTRAINT system_describes_system_id_fk FOREIGN KEY (system_id) REFERENCES meta.systems(system_id) ON DELETE CASCADE ON UPDATE CASCADE,
	CONSTRAINT cycle_algo_describes_algo_id_fk FOREIGN KEY (algo_id) REFERENCES meta.cycle_algo(cycle_algo_id) ON DELETE CASCADE ON UPDATE CASCADE
);


GRANT SELECT ON TABLE tsdata.system_cycle TO customer_role;
GRANT SELECT, INSERT, UPDATE ON TABLE tsdata.system_cycle TO eos_db_consumer;
GRANT SELECT, INSERT ON TABLE tsdata.step_data TO eos_db_consumer;
GRANT SELECT ON TABLE meta.strings TO eos_db_consumer;
GRANT SELECT ON TABLE meta.systems TO eos_db_consumer;
GRANT SELECT ON TABLE meta.customers TO eos_db_consumer;
GRANT SELECT ON TABLE meta.group_levels TO eos_db_consumer;
GRANT SELECT ON TABLE meta.group_types TO eos_db_consumer;

CREATE INDEX idx_system_cycle_system_algo_end_time ON tsdata.system_cycle(system_id, algo_id, end_time);
