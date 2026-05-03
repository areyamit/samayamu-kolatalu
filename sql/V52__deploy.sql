-- GENERATED from release/V52.txt. Do not edit it manually.

-- >>> sql/V52_drop_tables.sql
DROP TABLE IF EXISTS meta.soh_components;
DROP TABLE IF EXISTS meta.soh_components;
DROP TABLE IF EXISTS  tsdata.string_cycle;
DROP TABLE IF EXISTS tsdata.system_cycle;

-- >>> DDL/Table/meta/soh_component_metrics.sql
DROP TABLE IF EXISTS meta.soh_components;

CREATE TABLE IF NOT EXISTS meta.soh_component_metrics  (
	soh_component_metric_id int4 NOT NULL,
	labels text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	current_version_ind bool DEFAULT true NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT soh_component_metrics_pkey PRIMARY KEY (soh_component_metric_id)
);

GRANT SELECT ON TABLE meta.soc_versions TO customer_role;

-- >>> DDL/Table/tsdata/step_soh_components.sql
DROP TABLE IF EXISTS tsdata.step_soh_components;

CREATE TABLE tsdata.step_soh_components (
	step_soh_component_id int4 GENERATED ALWAYS AS IDENTITY( INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 START 1 CACHE 1 NO CYCLE) NOT NULL,
	step_soh_component_metric_id int4 NULL,
	string_id int4 NULL,
	step_sequence int8 NULL,
	step_value numeric(3,2) NULL,
	seq_num int4 NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
	CONSTRAINT step_soh_components_pkey PRIMARY KEY (step_soh_component_id),
    CONSTRAINT step_soh_component_metric_id_defines_metric_fk FOREIGN KEY (step_soh_component_metric_id) REFERENCES meta.soh_component_metrics(soh_component_metric_id),
	CONSTRAINT string_scopes_step_soh_components_fk FOREIGN KEY (string_id) REFERENCES meta.strings(string_id)
);

GRANT SELECT, INSERT ON TABLE tsdata.step_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.step_data TO customer_role;
-- >>> DDL/Table/tsdata/system_cycle.sql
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

-- >>> DDL/Table/tsdata/string_cycle.sql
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

-- >>> DDL/Table/tsdata/alter_step_data.sql
ALTER TABLE tsdata.step_data 
ADD COLUMN IF NOT EXISTS plateau_energy NUMERIC(4,1) NULL,
ADD COLUMN IF NOT EXISTS step_sequence BIGINT NULL,
ADD COLUMN IF NOT EXISTS initial_soc NUMERIC(4,1) NULL,
ADD COLUMN IF NOT EXISTS final_soc NUMERIC(4,1) NULL;

-- >>> api_endpoints/system/api__get_fleet_cycle_summary.sql
DROP FUNCTION api.get_fleet_cycle_summary(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_cycle_summary(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(total_charged_energy numeric, total_discharged_energy numeric, 
		avg_efficiency numeric,
		total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric,
		avg_plateau_energy_efficiency numeric,
		avg_temperature numeric,
		avg_charging_duration_hours numeric, avg_discharging_duration_hours numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH temp_data as (
		select s.system_id, avg((temp01+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
			temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
			temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28) as avg_temp 
		from tsdata.temperature_data t 
		inner join meta.strings s 
			on s.string_id  = t.string_id 
		where t.clock_time >= in_start_date and t.clock_time <= in_end_date
		group by s.system_id 
	), duration_data as (
		select sc2.system_id, avg(sc.avg_charging_duration_hours) as avg_charging_duration_hours,
			avg(sc.avg_discharging_duration_hours) as avg_discharging_duration_hours 
		from tsdata.string_cycle sc  
		inner join meta.strings s 
			on s.string_id  = sc.string_id
		inner join tsdata.system_cycle sc2 
			on sc2.cycle_id = sc.cycle_id 
		inner join meta.vw_system sy
			on sy.system_id = sc2.system_id 
		where sc2.start_time >= in_start_date and sc2.end_time <= in_end_date
		group by sc2.system_id 
	)
	select sum(c.energy_charged) as total_charged_energy, 
		sum(c.energy_discharged) as total_discharged_energy,
		ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
		--sum(c.plateau_energy_charged) as total_charged_plateau_energy, 
		--sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
		--ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
		sum(COALESCE(c.plateau_energy_charged,c.energy_charged)) as total_charged_plateau_energy, 
		sum(COALESCE(c.plateau_energy_discharged, c.energy_discharged)) as total_discharged_plateau_energy, 
		ROUND(100.0 * avg(COALESCE(c.plateau_energy_efficiency, c.efficiency)), 2) as avg_plateau_energy_efficiency,
		avg(td.avg_temp) as avg_temperature,
		avg(dd.avg_charging_duration_hours) as avg_charging_duration_hours,
		avg(dd.avg_discharging_duration_hours) as avg_discharging_duration_hours
	FROM tsdata.system_cycle c
	INNER JOIN temp_data td ON td.system_id = c.system_id
	INNER JOIN duration_data dd ON dd.system_id = c.system_id
	WHERE c.start_time >= in_start_date AND c.end_time <= in_end_date
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_fleet_cycle_summary(timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/system/api__get_fleet_cycle_list.sql
 DROP FUNCTION api.get_fleet_cycle_list(timestamptz, timestamptz);
 
CREATE OR REPLACE FUNCTION api.get_fleet_cycle_list(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(system_id integer, system_name text, customer_id integer, customer_name text, "state" varchar(3), cycle_count bigint,
		total_charged_energy numeric, total_discharged_energy numeric, 
		total_discharged_energy_per_pbu numeric,
		min_efficiency numeric,
		max_efficiency numeric,
		avg_efficiency numeric,
		total_charged_plateau_energy numeric, 
		total_discharged_plateau_energy numeric,
		total_discharged_plateau_energy_per_pbu numeric,
		min_plateau_energy_efficiency numeric,
		max_plateau_energy_efficiency numeric,
		avg_plateau_energy_efficiency numeric,
		avg_string_count numeric,
		min_temperature numeric,
		max_temperature numeric,
		avg_temperature numeric,
		min_charging_duration_hours numeric,
		max_charging_duration_hours numeric,
		avg_charging_duration_hours numeric,
		min_discharging_duration_hours numeric,
		max_discharging_duration_hours numeric,
		avg_discharging_duration_hours numeric
		)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH string_avg_temp as (
		select ss.system_id, ss.string_id, (temp01+temp02+temp03+temp04+temp05+temp06+temp07+temp08+temp09+temp10+
			temp11+temp12+temp13+temp14+temp15+temp16+temp17+temp18+temp19+temp20+
			temp21+temp22+temp23+temp24+temp25+temp26+temp27+temp28)/28.0 as avg_temp 
		from tsdata.temperature_data t 
		inner join meta.strings ss 
			on ss.string_id  = t.string_id 
		where t.clock_time >= in_start_date and t.clock_time <= in_end_date
	), temp_data as (
		select t2.system_id, 
			avg(avg_temp) as avg_temp,
			min(avg_temp) as min_temp,
			max(avg_temp) as max_temp
		from string_avg_temp t2
		group by t2.system_id
	), duration_data as (
		select sc2.system_id, 
			min(sc.avg_charging_duration_hours) as min_charging_duration_hours,
			max(sc.avg_charging_duration_hours) as max_charging_duration_hours,
			avg(sc.avg_charging_duration_hours) as avg_charging_duration_hours,
			min(sc.avg_discharging_duration_hours) as min_discharging_duration_hours,
			max(sc.avg_discharging_duration_hours) as max_discharging_duration_hours,
			avg(sc.avg_discharging_duration_hours) as avg_discharging_duration_hours
		from tsdata.string_cycle sc  
		inner join meta.strings s 
			on s.string_id  = sc.string_id
		inner join tsdata.system_cycle sc2 
			on sc2.cycle_id = sc.cycle_id 
		inner join meta.vw_system sy
			on sy.system_id = sc2.system_id 
		where sc2.start_time >= in_start_date and sc2.end_time <= in_end_date
		group by sc2.system_id 
	), system_cycle_data as (
		select s1.system_id, s1.system_name, 
			s1.customer_id, cust.customer_name,
			s1.state,
			count(c.cycle_id) as cycle_count, 
			sum(c.energy_charged) as total_charged_energy, 
			sum(c.energy_discharged) as total_discharged_energy, 
			CASE
				WHEN sum(c.string_count * 28) = 0 THEN 0
				ELSE sum(c.energy_discharged)/sum((c.string_count * 28))
			END AS total_discharged_energy_per_pbu,
			ROUND(100.0 * min(c.efficiency), 2) as min_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_efficiency,
			ROUND(100.0 * avg(c.efficiency), 2) as avg_efficiency,
			sum(c.plateau_energy_charged) as total_charged_plateau_energy, 
			sum(c.plateau_energy_discharged) as total_discharged_plateau_energy, 
			CASE
				WHEN sum(c.string_count * 28) = 0 THEN 0
				ELSE sum(c.plateau_energy_discharged)/sum((c.string_count * 28))
			END AS total_discharged_plateau_energy_per_pbu,
			ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_plateau_energy_efficiency,
			ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_plateau_energy_efficiency,
			ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_plateau_energy_efficiency,
			avg(c.string_count) as avg_string_count
		FROM tsdata.system_cycle c
		JOIN meta.vw_system s1 ON c.system_id =s1.system_id
		inner join meta.customers cust ON cust.customer_id = s1.customer_id
		WHERE c.start_time >= in_start_date AND c.end_time <= in_end_date
		GROUP BY s1.system_id, s1.system_name, s1.state, s1.customer_id, cust.customer_name
	)
	select s.system_id, s.system_name, 
		s.customer_id, s.customer_name,
		s.state,
		s.cycle_count, 
		s.total_charged_energy, 
		s.total_discharged_energy, 
		s.total_discharged_energy_per_pbu, 
		s.min_efficiency,
		s.max_efficiency,
		s.avg_efficiency,
		COALESCE(s.total_charged_plateau_energy, s.total_charged_energy) as total_charged_plateau_energy,
		COALESCE(s.total_discharged_plateau_energy, s.total_discharged_energy) as total_discharged_plateau_energy,
		COALESCE(s.total_discharged_plateau_energy_per_pbu, s.total_discharged_energy_per_pbu) as total_discharged_plateau_energy_per_pbu,
		COALESCE(s.min_plateau_energy_efficiency, s.min_efficiency) as min_plateau_energy_efficiency,
		COALESCE(s.max_plateau_energy_efficiency, s.max_efficiency) as max_plateau_energy_efficiency,
		COALESCE(s.avg_plateau_energy_efficiency, s.avg_efficiency) as avg_plateau_energy_efficiency,
		s.avg_string_count,
		td.min_temp as min_temperature,
		td.max_temp as max_temperature,
		td.avg_temp as avg_temperature,
		dd.min_charging_duration_hours,
		dd.max_charging_duration_hours,
		dd.avg_charging_duration_hours,
		dd.min_discharging_duration_hours,
		dd.max_discharging_duration_hours,
		dd.avg_discharging_duration_hours
	FROM system_cycle_data s
	INNER JOIN temp_data td ON td.system_id = s.system_id
	INNER JOIN duration_data dd ON dd.system_id = s.system_id
	ORDER BY s.system_name
;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_fleet_cycle_list(timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/system/api__get_system_cycle_summary.sql
DROP FUNCTION api.get_system_cycle_summary(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_cycle_summary(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(system_id integer, system_name text, cycle_count bigint,
		total_charged_energy numeric, total_discharged_energy numeric, system_efficiency numeric,
		min_cycle_charged_energy numeric, min_cycle_discharged_energy numeric,
		max_cycle_charged_energy numeric, max_cycle_discharged_energy numeric,
		avg_cycle_charged_energy numeric, avg_cycle_discharged_energy numeric,
		min_cycle_efficiency numeric, max_cycle_efficiency numeric, avg_cycle_efficiency numeric,
		total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric,
		min_cycle_charged_plateau_energy numeric, min_cycle_discharged_plateau_energy numeric,
		max_cycle_charged_plateau_energy numeric, max_cycle_discharged_plateau_energy numeric,
		avg_cycle_charged_plateau_energy numeric, avg_cycle_discharged_plateau_energy numeric,
		min_cycle_plateau_energy_efficiency numeric, max_cycle_plateau_energy_efficiency numeric, avg_cycle_plateau_energy_efficiency numeric,
		min_cycle_string_count integer,max_cycle_string_count integer, avg_cycle_string_count numeric,
		avg_cycle_start_soc numeric, avg_cycle_end_soc numeric)

 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	select s.system_id, s.system_name, count(*) as cycle_count,
		sum(c.energy_charged) as total_charged_energy,
		sum(c.energy_discharged) as total_discharged_energy,
		ROUND(100.0 * sum(c.energy_discharged)/sum(c.energy_charged), 2) as system_efficiency,
		min(c.energy_charged) as min_cycle_charged_energy,
		min(c.energy_discharged) as min_cycle_discharged_energy,
		max(c.energy_charged) as max_cycle_charged_energy,
		max(c.energy_discharged) as max_cycle_discharged_energy,
		avg(c.energy_charged) as avg_cycle_charged_energy,
		avg(c.energy_discharged) as avg_cycle_discharged_energy,
		ROUND(100.0 * min(c.efficiency), 2) as min_cycle_efficiency,
		ROUND(100.0 * max(c.efficiency), 2) as max_cycle_efficiency,
		ROUND(100.0 * avg(c.efficiency), 2) as avg_cycle_efficiency,
		--sum(c.plateau_energy_charged) as total_charged_plateau_energy,
		--sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
		--min(c.plateau_energy_charged) as min_cycle_charged_plateau_energy,
		--min(c.plateau_energy_discharged) as min_cycle_discharged_plateau_energy,
		--max(c.plateau_energy_charged) as max_cycle_charged_plateau_energy,
		--max(c.plateau_energy_discharged) as max_cycle_discharged_plateau_energy,
		--avg(c.plateau_energy_charged) as avg_cycle_charged_plateau_energy,
		--avg(c.plateau_energy_discharged) as avg_cycle_discharged_plateau_energy,
		--ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_cycle_plateau_energy_efficiency,
		--ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_cycle_plateau_energy_efficiency,
		--ROUND(100.0 * avg(c.plateau_energy_efficiency), 2) as avg_cycle_plateau_energy_efficiency,
		sum(COALESCE(c.plateau_energy_charged, c.energy_charged)) as total_charged_plateau_energy,
		sum(COALESCE(c.plateau_energy_discharged, c.energy_discharged)) as total_discharged_plateau_energy,
		min(COALESCE(c.plateau_energy_charged, c.energy_charged)) as min_cycle_charged_plateau_energy,
		min(COALESCE(c.plateau_energy_discharged, c.energy_discharged)) as min_cycle_discharged_plateau_energy,
		max(COALESCE(c.plateau_energy_charged, c.energy_charged)) as max_cycle_charged_plateau_energy,
		max(COALESCE(c.plateau_energy_discharged, c.energy_discharged)) as max_cycle_discharged_plateau_energy,
		avg(COALESCE(c.plateau_energy_charged, c.energy_charged)) as avg_cycle_charged_plateau_energy,
		avg(COALESCE(c.plateau_energy_discharged, c.energy_discharged)) as avg_cycle_discharged_plateau_energy,
		ROUND(100.0 * min(COALESCE(c.plateau_energy_efficiency,c.efficiency)), 2) as min_cycle_plateau_energy_efficiency,
		ROUND(100.0 * max(COALESCE(c.plateau_energy_efficiency,c.efficiency)), 2) as max_cycle_plateau_energy_efficiency,
		ROUND(100.0 * avg(COALESCE(c.plateau_energy_efficiency,c.efficiency)), 2) as avg_cycle_plateau_energy_efficiency,
		min(c.string_count) as min_cycle_string_count,
		max(c.string_count) as max_cycle_string_count,
		avg(c.string_count) as avg_cycle_string_count,
		avg(c.start_avg_soc) as avg_cycle_start_soc,
		avg(c.end_avg_soc) as avg_cycle_end_soc
	FROM tsdata.system_cycle c
	JOIN meta.vw_system s ON c.system_id =s.system_id
	WHERE s.system_id = in_system_id -- Filter by input system ID
		AND c.start_time >= in_start_date AND c.end_time <= in_end_date
	GROUP BY s.system_id, s.system_name
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_cycle_summary(int4, timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/system/api__get_system_cycle_list.sql
DROP FUNCTION api.get_system_cycle_list(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_cycle_list(in_system_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(cycle_id bigint, system_cycle_count integer, start_time timestamp with time zone, end_time timestamp with time zone, 
		charged_energy numeric, discharged_energy numeric, discharged_energy_per_pbu numeric, efficiency numeric,
		charged_plateau_energy numeric, discharged_plateau_energy numeric, plateau_energy_efficiency numeric,
		min_string_charged_energy numeric,
		max_string_charged_energy numeric,
		avg_string_charged_energy numeric,
		min_string_discharged_energy numeric,
		max_string_discharged_energy numeric,
		avg_string_discharged_energy numeric,
		string_count integer, completed bool)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get all system cycle for a given system that belongs to the customer on a given date range
	WITH cycle_string_data as (
		-- get the charge and discharge duration
		select sc.cycle_id, 
			min(sc.energy_charged) as min_string_charged_energy, 
			max(sc.energy_charged) as max_string_charged_energy, 
			avg(sc.energy_charged) as avg_string_charged_energy, 
			min(sc.energy_discharged) as min_string_discharged_energy, 
			max(sc.energy_discharged) as max_string_discharged_energy, 
			avg(sc.energy_discharged) as avg_string_discharged_energy
		FROM tsdata.string_cycle sc
		INNER JOIN tsdata.system_cycle c
			ON c.cycle_id = sc.cycle_id
		INNER JOIN meta.vw_system s ON c.system_id =s.system_id
		WHERE c.system_id = in_system_id -- Filter by input in_system_id
		GROUP BY sc.cycle_id
	)
	select c.cycle_id, c.system_cycle_count, c.start_time,c.end_time,
		c.energy_charged as charged_energy, c.energy_discharged as discharged_energy,
		CASE
			WHEN c.string_count = 0 THEN 0
			ELSE c.energy_discharged/(c.string_count * 28)
		END AS discharged_energy_per_pbu,
		ROUND(100.0 * c.efficiency, 2) as efficiency,
		--c.plateau_energy_charged as charged_plateau_energy,c.plateau_energy_discharged as discharged_plateau_energy,
		COALESCE(c.plateau_energy_charged,c.energy_charged) as charged_plateau_energy,
		COALESCE(c.plateau_energy_discharged, c.energy_discharged) as discharged_plateau_energy,
		--ROUND(100.0 * c.plateau_energy_efficiency, 2) as plateau_energy_efficiency,
		ROUND(100.0 * COALESCE(c.plateau_energy_efficiency,c.efficiency), 2) as plateau_energy_efficiency,
		csd.min_string_charged_energy,
		csd.max_string_charged_energy,
		csd.avg_string_charged_energy,
		csd.min_string_discharged_energy,
		csd.max_string_discharged_energy,
		csd.avg_string_discharged_energy,
		c.string_count, c.completed
	FROM tsdata.system_cycle c
	INNER JOIN meta.vw_system s ON c.system_id =s.system_id
	INNER JOIN cycle_string_data csd ON csd.cycle_id = c.cycle_id
	WHERE s.system_id = in_system_id -- Filter by input system ID
		AND c.start_time >= in_start_date AND c.end_time <= in_end_date
	ORDER BY c.system_cycle_count
;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_cycle_list(int4, timestamptz, timestamptz) TO customer_role;

-- >>> api_endpoints/system/api__get_system_cycle_groups_summary.sql
DROP FUNCTION api.get_system_cycle_groups_summary(int4);

CREATE OR REPLACE FUNCTION api.get_system_cycle_groups_summary(in_cycle_id integer)
 RETURNS TABLE(system_id integer,
		system_name text,
		start_time timestamp with time zone, 
		end_time timestamp with time zone,
		total_charged_energy numeric, 
		total_discharged_energy numeric,
		efficiency numeric,
		total_charged_plateau_energy numeric, 
		total_discharged_plateau_energy numeric,
		plateau_energy_efficiency numeric,
		min_charging_duration_hours numeric,
		max_charging_duration_hours numeric,
		avg_charging_duration_hours numeric,
		min_discharging_duration_hours numeric,
		max_discharging_duration_hours numeric,
		avg_discharging_duration_hours numeric,
		string_count integer,
		avg_cycle_start_soc numeric, avg_cycle_end_soc numeric,
		nameplate_energy numeric,
		remaining_energy numeric,
		unused_energy numeric
		)

 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Get the summary metrics for this cycle
	WITH cycle_string_data as (
		-- get the charge and discharge duration
		select sc.cycle_id, 
			min(sc.avg_charging_duration_hours) as min_charging_duration_hours, 
			max(sc.avg_charging_duration_hours) as max_charging_duration_hours, 
			avg(sc.avg_charging_duration_hours) as avg_charging_duration_hours, 
			min(sc.avg_discharging_duration_hours) as min_discharging_duration_hours,
			max(sc.avg_discharging_duration_hours) as max_discharging_duration_hours,
			avg(sc.avg_discharging_duration_hours) as avg_discharging_duration_hours
		FROM tsdata.string_cycle sc
		WHERE sc.cycle_id = in_cycle_id -- Filter by input in_cycle_id
		GROUP BY sc.cycle_id
	)
	select c.system_id, sy.system_name, c.start_time,c.end_time,
		c.energy_charged as total_charged_energy,
		c.energy_discharged as total_discharged_energy,
		ROUND(100.0 * c.efficiency, 2) as efficiency,
		--c.plateau_energy_charged as total_charged_plateau_energy,
		--c.plateau_energy_discharged as total_discharged_plateau_energy,
		--c.plateau_energy_efficiency,
		COALESCE(c.plateau_energy_charged, c.energy_charged) as total_charged_plateau_energy,
		COALESCE(c.plateau_energy_discharged, c.energy_discharged) as total_discharged_plateau_energy,
		ROUND(100.0 * COALESCE(c.plateau_energy_efficiency,c.efficiency), 2) as plateau_energy_efficiency,
		scd.min_charging_duration_hours,
		scd.max_charging_duration_hours,
		scd.avg_charging_duration_hours,
		scd.min_discharging_duration_hours,
		scd.max_discharging_duration_hours,
		scd.avg_discharging_duration_hours,
		c.string_count,
		c.start_avg_soc as avg_cycle_start_soc,
		c.end_avg_soc as avg_cycle_end_soc,
		sy.nameplate_energy,
		sy.nameplate_energy * (c.start_avg_soc - c.end_avg_soc) as remaining_energy, --Remaining Energy = (End SoC - Start SoC) * system_nameplate_energy
		c.energy_charged - (c.energy_discharged + (sy.nameplate_energy * (c.start_avg_soc - c.end_avg_soc))) as unused_energy --Unused Energy = (Charge Energy) - (Discharge Energy + Remaining Energy)
	FROM tsdata.system_cycle c
	JOIN meta.vw_system sy ON c.system_id =sy.system_id
	INNER JOIN cycle_string_data scd ON scd.cycle_id = c.cycle_id
	WHERE c.cycle_id = in_cycle_id -- Filter by input in_cycle_id
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_cycle_groups_summary(int4) TO customer_role;

-- >>> api_endpoints/system/api__get_system_cycle_groups_list.sql
DROP FUNCTION api.get_system_cycle_groups_list(int4);

CREATE OR REPLACE FUNCTION api.get_system_cycle_groups_list(in_cycle_id integer)
 RETURNS TABLE(group_id integer, group_name text,
		total_charged_energy numeric, total_discharged_energy numeric, avg_efficiency numeric,
		min_cycle_charged_energy numeric, min_cycle_discharged_energy numeric,
		max_cycle_charged_energy numeric, max_cycle_discharged_energy numeric,
		min_efficiency numeric, max_efficiency numeric,
		total_charged_plateau_energy numeric, total_discharged_plateau_energy numeric, avg_plateau_energy_efficiency numeric,
		min_cycle_charged_plateau_energy numeric, min_cycle_discharged_plateau_energy numeric,
		max_cycle_charged_plateau_energy numeric, max_cycle_discharged_plateau_energy numeric,
		min_plateau_energy_efficiency numeric, max_plateau_energy_efficiency numeric,
		string_count bigint,
		start_avg_soc numeric, end_avg_soc numeric)

 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
	-- Get all the top groups for this cycle and it's corresponding metrics
	WITH RECURSIVE tree_path AS (
		-- Anchor member: Selects all top-level nodes (roots)
		SELECT
			gl.group_id,
			gl.parent_group_id,
			gl.group_id AS top_level_ancestor_group_id,
			gl.level_num,
			gl.group_type_id,
			gl.group_instance_label as group_instance
		FROM
			meta.group_levels gl
		inner join tsdata.system_cycle sc 
			on sc.system_id = gl.system_id
		inner join meta.vw_system s on s.system_id = sc.system_id
		WHERE
			gl.parent_group_id =0 and sc.cycle_id = in_cycle_id

		UNION ALL

		-- Recursive member: Finds children of the current level
		SELECT
			t.group_id,
			t.parent_group_id,
			tp.top_level_ancestor_group_id,
			t.level_num,
			tp.group_type_id,
			tp.group_instance
		FROM
			meta.group_levels t
		INNER JOIN
			tree_path tp ON t.parent_group_id = tp.group_id
	), leaf_groups as (
		SELECT
			*
		FROM
			tree_path
		where level_num = (select max(level_num) from tree_path)
	), group_string as (
		select g.top_level_ancestor_group_id as group_id, gt.group_name, g.group_instance, s.string_id 
		from meta.strings s 
	inner join leaf_groups g
	on g.group_id = s.group_id and s.logical_delete_ind=false
	inner join meta.group_types gt 
		on gt.group_type_id = g.group_type_id
	order by g.top_level_ancestor_group_id, s.string_id
	), final_aggr as (
		select
			gs.group_id, 
			(rtrim(gs.group_name,'s')||' '|| LPAD(gs.group_instance::TEXT, 2, '0')) as group_name,
			sum(c.energy_charged) as total_charged_energy,
			sum(c.energy_discharged) as total_discharged_energy,
			ROUND(100.0 * 
			CASE
				WHEN sum(c.energy_charged) = 0 THEN 0
				ELSE sum(c.energy_discharged)/sum(c.energy_charged)
			END, 2) AS avg_efficiency,			
			min(c.energy_charged) as min_cycle_charged_energy,
			min(c.energy_discharged) as min_cycle_discharged_energy,
			max(c.energy_charged) as max_cycle_charged_energy,
			max(c.energy_discharged) as max_cycle_discharged_energy,
			ROUND(100.0 * min(c.efficiency), 2) as min_efficiency,
			ROUND(100.0 * max(c.efficiency), 2) as max_efficiency,

			sum(c.plateau_energy_charged) as total_charged_plateau_energy,
			sum(c.plateau_energy_discharged) as total_discharged_plateau_energy,
			ROUND(100.0 * 
			CASE
				WHEN sum(c.plateau_energy_charged) = 0 THEN 0
				ELSE sum(c.plateau_energy_discharged)/sum(c.plateau_energy_charged)
			END, 2) AS avg_plateau_energy_efficiency,			

			min(c.plateau_energy_charged) as min_cycle_charged_plateau_energy,
			min(c.plateau_energy_discharged) as min_cycle_discharged_plateau_energy,
			max(c.plateau_energy_charged) as max_cycle_charged_plateau_energy,
			max(c.plateau_energy_discharged) as max_cycle_discharged_plateau_energy,
			ROUND(100.0 * min(c.plateau_energy_efficiency), 2) as min_plateau_energy_efficiency,
			ROUND(100.0 * max(c.plateau_energy_efficiency), 2) as max_plateau_energy_efficiency,
		
			count(c.string_id) as string_count,
			avg(c.start_avg_soc) as start_avg_soc,
			avg(c.end_avg_soc) as end_avg_soc
		from tsdata.string_cycle c
		inner join group_string gs
			on gs.string_id = c.string_id
			and c.cycle_id = in_cycle_id
		group by gs.group_id, gs.group_name, gs.group_instance

	) select f.group_id, 
			f.group_name,
			f.total_charged_energy,
			f.total_discharged_energy,
			f.avg_efficiency,			
			f.min_cycle_charged_energy,
			f.min_cycle_discharged_energy,
			f.max_cycle_charged_energy,
			f.max_cycle_discharged_energy,
			f.min_efficiency,
			f.max_efficiency,

			COALESCE(f.total_charged_plateau_energy,f.total_charged_energy) AS total_charged_plateau_energy,			

			COALESCE(f.total_discharged_plateau_energy,f.total_discharged_energy) AS total_discharged_plateau_energy,			

			COALESCE(f.avg_plateau_energy_efficiency, f.avg_efficiency) AS avg_plateau_energy_efficiency,			

			COALESCE(f.min_cycle_charged_plateau_energy, f.min_cycle_charged_energy) AS min_cycle_charged_plateau_energy,			

			COALESCE(f.min_cycle_discharged_plateau_energy, f.min_cycle_discharged_energy) AS min_cycle_discharged_plateau_energy,			

			COALESCE(f.max_cycle_charged_plateau_energy, f.max_cycle_charged_energy) AS max_cycle_charged_plateau_energy,			

			COALESCE(f.max_cycle_discharged_plateau_energy, f.max_cycle_discharged_energy) AS max_cycle_discharged_plateau_energy,

			COALESCE(f.min_plateau_energy_efficiency, f.min_efficiency) AS min_plateau_energy_efficiency,

			COALESCE(f.max_plateau_energy_efficiency, f.max_efficiency) AS max_plateau_energy_efficiency,

			f.string_count,
			f.start_avg_soc,
			f.end_avg_soc
		from final_aggr f
;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_system_cycle_groups_list(int4) TO customer_role;
