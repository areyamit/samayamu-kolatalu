-- GENERATED from release/V56.txt. Do not edit it manually.

-- >>> DDL/Table/tsdata/step_soh_data.sql
-- tsdata.step_soh_data definition

-- Drop table

-- DROP TABLE tsdata.step_soh_data;

CREATE SEQUENCE tsdata.step_soh_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 2147483647
	START 1
	CACHE 1
	NO CYCLE;

CREATE TABLE tsdata.step_soh_data (
	step_soh_id int4 DEFAULT nextval('tsdata.step_soh_id_seq'::regclass) NOT NULL,
	string_id int4 NOT NULL,
	string_soh numeric(3, 2) NULL,
	step_soh numeric(3, 2) NULL,
	soh_version_id int4 NOT NULL,
	clock_time timestamp NOT NULL,
	soh01 numeric(3, 2) NULL,
	soh02 numeric(3, 2) NULL,
	soh03 numeric(3, 2) NULL,
	soh04 numeric(3, 2) NULL,
	soh05 numeric(3, 2) NULL,
	soh06 numeric(3, 2) NULL,
	soh07 numeric(3, 2) NULL,
	soh08 numeric(3, 2) NULL,
	soh09 numeric(3, 2) NULL,
	soh10 numeric(3, 2) NULL,
	soh11 numeric(3, 2) NULL,
	soh12 numeric(3, 2) NULL,
	soh13 numeric(3, 2) NULL,
	soh14 numeric(3, 2) NULL,
	soh15 numeric(3, 2) NULL,
	soh16 numeric(3, 2) NULL,
	soh17 numeric(3, 2) NULL,
	soh18 numeric(3, 2) NULL,
	soh19 numeric(3, 2) NULL,
	soh20 numeric(3, 2) NULL,
	soh21 numeric(3, 2) NULL,
	soh22 numeric(3, 2) NULL,
	soh23 numeric(3, 2) NULL,
	soh24 numeric(3, 2) NULL,
	soh25 numeric(3, 2) NULL,
	soh26 numeric(3, 2) NULL,
	soh27 numeric(3, 2) NULL,
	soh28 numeric(3, 2) NULL,
	step_sequence int8 NULL,
	seq_num int4 NULL,
	create_ts timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL
);
CREATE INDEX step_soh_data_clock_time_idx ON tsdata.step_soh_data USING btree (clock_time DESC);


-- tsdata.step_soh_data foreign keys

ALTER TABLE tsdata.step_soh_data ADD CONSTRAINT string_soh_data_fkey FOREIGN KEY (string_id) REFERENCES meta.strings(string_id) ON DELETE CASCADE ON UPDATE CASCADE;


GRANT SELECT, INSERT ON TABLE tsdata.step_soh_data TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.step_soh_data TO customer_role;

GRANT SELECT, INSERT ON TABLE tsdata.step_soh_components TO eos_db_consumer;
GRANT SELECT ON TABLE tsdata.step_soh_components TO customer_role;


GRANT USAGE ON SEQUENCE tsdata.step_soh_id_seq to eos_db_consumer;
