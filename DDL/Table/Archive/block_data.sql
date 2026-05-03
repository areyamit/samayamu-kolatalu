
CREATE TABLE tsdata.block_data (
	clock_time timestamptz NOT NULL,
	block_power int4 NULL,
	mxcp int4 NULL,
	mxdp int4 NULL,
	block_id int4 NOT NULL,
	create_ts timestamptz NOT NULL,
	CONSTRAINT block_describes_data_fk FOREIGN KEY (block_id) REFERENCES meta.blocks(block_id)
);
CREATE INDEX block_data_clock_time_idx ON tsdata.block_data USING btree (clock_time DESC);

-- Table Triggers

create trigger ts_cagg_invalidation_trigger after
insert
    or
delete
    or
update
    on
    tsdata.block_data for each row execute function _timescaledb_functions.continuous_agg_invalidation_trigger('32');
create trigger ts_insert_blocker before
insert
    on
    tsdata.block_data for each row execute function _timescaledb_functions.insert_blocker();
