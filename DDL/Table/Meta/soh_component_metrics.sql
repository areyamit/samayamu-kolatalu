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
