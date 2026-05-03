CREATE TABLE meta.battery (
	battery_id serial4 NOT NULL,
	battery_serial_number text NOT NULL,
	capacity numeric NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT battery_battery_serial_number_key UNIQUE (battery_serial_number),
	CONSTRAINT battery_pkey PRIMARY KEY (battery_id)
);