CREATE OR REPLACE FUNCTION tsdata.get_inverter_power(in_start_date date, in_end_date date, in_inverter_id integer)
 RETURNS TABLE(total_power numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN 
 
    RETURN QUERY
	select v.string_id, v.sensor_location, 
	sum(v.voltage01*c.current01+v.voltage02*c.current02+v.voltage03*c.current03+v.voltage04*c.current04+v.voltage05*c.current05+
	v.voltage06*c.current06+v.voltage07*c.current07+v.voltage08*c.current08+v.voltage09*c.current09+v.voltage10*c.current10+
	v.voltage11*c.current11+v.voltage12*c.current12+v.voltage13*c.current13+v.voltage14*c.current14+v.voltage15*c.current15+
	v.voltage16*c.current16+v.voltage17*c.current17+v.voltage18*c.current18+v.voltage19*c.current19+v.voltage20*c.current20+
	v.voltage21*c.current21+v.voltage22*c.current22+v.voltage23*c.current23+v.voltage24*c.current24+v.voltage25*c.current25+
	v.voltage26*c.current26+v.voltage27*c.current27+v.voltage28*c.current28) as string_power
	from current_data c join voltage_data v on v.string_id = c.string_id and v.sensor_location=c.sensor_location
			and v.clock_time=c.clock_time
        inner JOIN meta.strings st ON st.string_id = v.string_id and st.current_version_ind = true
        inner JOIN meta.cubes cu ON cu.cube_id  = st.cube_id  and cu.current_version_ind = TRUE
        inner JOIN meta.blocks bd ON bd.block_id = cu.block_id
			and bd.inverter_id = in_inverter_id
	group by bd.inverter_id;
END;       
 
$function$

