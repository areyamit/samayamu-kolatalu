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

GRANT SELECT, INSERT ON TABLE tsdata.step_soh_components TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.step_soh_components TO customer_role;
