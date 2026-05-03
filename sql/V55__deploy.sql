-- GENERATED from release/V55.txt. Do not edit it manually.

-- >>> Data/V55_insert_lookup.sql
GRANT USAGE ON SEQUENCE tsdata.step_soh_components_step_soh_component_id_seq to eos_db_consumer;

INSERT INTO meta.soh_component_metrics
(soh_component_metric_id, labels, logical_delete_ind, current_version_ind, last_effective_ts, insert_ts)
VALUES 
    (0, 'no value calculated', false, true, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP),
    (1, 'pbu_voltage_spread_max_norm', false, true, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP),
    (2, 'pbu_voltage_spread_avg_norm', false, true, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP),
    (3, 'dvdt_local_norm', false, true, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP),
    (4, 'dvdt_absolute_norm', false, true, '9999-12-31 00:00:00-05'::timestamp with time zone, CURRENT_TIMESTAMP);


INSERT INTO meta.soc_versions
(soc_version_id, version_name, comment_desc, logical_delete_ind, current_version_ind, first_effective_ts, last_effective_ts)
VALUES
    (0, 'null payload', 'empty payload', false, true, CURRENT_TIMESTAMP, '9999-12-31 00:00:00-05'::timestamp with time zone),
    (1, 'v2.0.0', 'version 2', false, true, CURRENT_TIMESTAMP, '9999-12-31 00:00:00-05'::timestamp with time zone);
