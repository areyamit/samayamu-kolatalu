-- meta.battery definition

-- Drop table

-- DROP TABLE meta.battery;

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



-- meta.component_battery_assignment definition

-- Drop table

-- DROP TABLE meta.component_battery_assignment;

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


-- meta.component_battery_assignment foreign keys

ALTER TABLE meta.component_battery_assignment ADD CONSTRAINT component_battery_assignment_battery_id_fkey FOREIGN KEY (battery_id) REFERENCES meta.battery(battery_id);





-- meta.component_system_assignment definition

-- Drop table

-- DROP TABLE meta.component_system_assignment;

CREATE TABLE meta.component_system_assignment (
	assignment_id serial4 NOT NULL,
	component_id int4 NOT NULL,
	system_id int4 NOT NULL,
	group_id int4 NULL,
	user_updated text NOT NULL,
	reason_updated text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT component_system_assignment_pkey PRIMARY KEY (assignment_id)
);



-- meta.component_types definition

-- Drop table

-- DROP TABLE meta.component_types;

CREATE TABLE meta.component_types (
	component_type_id serial4 NOT NULL,
	code text NOT NULL,
	component_name text NOT NULL,
	group_type_id int4 NULL,
	has_location bool DEFAULT false NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT component_types__pkey PRIMARY KEY (component_type_id)
);




-- meta.components definition

-- Drop table

-- DROP TABLE meta.components;

CREATE TABLE meta.components (
	component_id serial4 NOT NULL,
	component_name text NOT NULL,
	component_serial_number int4 NOT NULL,
	component_type_id int4 NOT NULL,
	code text NOT NULL,
	hostname text NULL,
	ip_address text NULL,
	"location" text NULL,
	provider text NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT components_pkey PRIMARY KEY (component_id)
);



-- meta.device_types definition

-- Drop table

-- DROP TABLE meta.device_types;

CREATE TABLE meta.device_types (
	device_type_id serial4 NOT NULL,
	code text NOT NULL,
	device_name text NOT NULL,
	logical_delete_ind bool DEFAULT false NOT NULL,
	last_effective_ts timestamptz DEFAULT '9999-12-31 00:00:00-05'::timestamp with time zone NOT NULL,
	insert_ts timestamptz DEFAULT CURRENT_TIMESTAMP NULL,
	CONSTRAINT device_type__pkey PRIMARY KEY (device_type_id)
);



-- meta.devices definition

-- Drop table

-- DROP TABLE meta.devices;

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


-- meta.devices foreign keys

ALTER TABLE meta.devices ADD CONSTRAINT device_type_id_fkey FOREIGN KEY (device_type_id) REFERENCES meta.device_types(device_type_id);