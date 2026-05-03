alter function api.get_customer_vcp_trend(
	in_customer_id integer, 
	in_start_date timestamp without time zone,
	in_end_date timestamp without time zone, 
	in_time_bucket character varying) 
rename to get_customer_power_voltage_current_trend;

alter function api.get_system_vcp_trend(
	in_system_id integer, 
	in_start_date timestamp without time zone,
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
rename to get_system_power_voltage_current_trend;

alter function api.get_group_vcp_trend(
	in_group_id integer, 
	in_system_id integer, 
	in_start_date timestamp without time zone, 
	in_end_date timestamp without time zone, 
	in_time_bucket character varying)
rename to get_group_power_voltage_current_trend;
