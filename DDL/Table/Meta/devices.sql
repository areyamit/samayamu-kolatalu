CREATE TABLE meta.devices (
	device_id serial4 NOT NULL,
	device_type_id int4 NOT NULL,
	device_serial_number int4 NOT NULL,
	hostname text NULL,
	ip_address text NULL,
	provider text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT devices_pkey PRIMARY KEY (device_id)
);


ALTER TABLE meta.devices ADD CONSTRAINT device_type_id_fkey FOREIGN KEY (device_type_id) REFERENCES meta.device_types(device_type_id);