CREATE TABLE meta.component_battery_assignment (
	assignment_id serial4 NOT NULL,
	component_id int4 NOT NULL,
	battery_id int4 NOT NULL,
	tray_number int4 NOT NULL,
	pbu_position int4 NOT NULL,
	battery_pos int4 NOT NULL,
	user_updated text NOT NULL,
	reason_updated text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT component_battery_assignment_battery_pos_check CHECK (((battery_pos >= 1) AND (battery_pos <= 4))),
	CONSTRAINT component_battery_assignment_pbu_position_check CHECK (((pbu_position >= 1) AND (pbu_position <= 28))),
	CONSTRAINT component_battery_assignment_pkey PRIMARY KEY (assignment_id),
	CONSTRAINT component_battery_assignment_tray_number_check CHECK (((tray_number >= 1) AND (tray_number <= 12)))
);

ALTER TABLE meta.component_battery_assignment ADD CONSTRAINT component_battery_assignment_battery_id_fkey FOREIGN KEY (battery_id) REFERENCES meta.battery(battery_id);
