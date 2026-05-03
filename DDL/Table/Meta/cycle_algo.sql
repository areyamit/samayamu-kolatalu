-- ============================================================================
-- meta.cycle_algo Table
-- enumerations for algorithm for generating system cycles
-- ============================================================================
CREATE TABLE IF NOT EXISTS meta.cycle_algo (
    cycle_algo_id SMALLINT NOT null PRIMARY KEY,
    algo_name text NOT null,
    active bool NOT NULL,
    default_start_time TIME NULL,
    default_end_time TIME NULL    
);

GRANT SELECT, INSERT, UPDATE ON TABLE meta.cycle_algo TO eos_db_consumer;
GRANT SELECT ON TABLE meta.cycle_algo TO customer_role;

DO $$
	BEGIN
		IF NOT EXISTS(select 1 as existing from meta.cycle_algo where cycle_algo_id=1) THEN
            INSERT INTO meta.cycle_algo (cycle_algo_id, algo_name, active, default_start_time, default_end_time) values 
                (1, '24-Hour Periodic Cycle', False, '00:00', '23:59:59'), 
                (2, 'Clustering Logic from Step Data', True, null, null);
        END IF;
	END; 
$$ LANGUAGE plpgsql;