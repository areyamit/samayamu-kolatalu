-- DROP FUNCTION api.get_cube_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_cube_list(in_block_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(cube_name text, temperature numeric, soc numeric, voltage numeric, cubeid integer)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    WITH  soc AS (
        SELECT
            AVG(sd.soc_avg) AS avg_soc,
		c.cube_id
        FROM
--            api.vw_customer cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
--		LEFT JOIN 
		api.vw_block b --ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.soc_data_daily_avg sd ON str.string_id = sd.string_id
        AND sd.bucket BETWEEN in_start_date AND in_end_date
        WHERE b.block_id = in_block_id
        GROUP BY c.cube_id),
     
	vol AS (
        SELECT
            SUM(spd.string_voltage_sum) AS voltage_sum,
		c.cube_id
        FROM
--            api.vw_customer cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
--		LEFT JOIN 
		api.vw_block b --ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.string_power_daily spd ON str.string_id = spd.string_id
        AND spd.bucket BETWEEN in_start_date AND in_end_date
        WHERE b.block_id = in_block_id
        GROUP BY c.cube_id),
   
    tmp AS (
        SELECT
            AVG(tdd.temp_avg) AS avg_temp,
		c.cube_id
        FROM
           --            api.vw_customer cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
--		LEFT JOIN 
		api.vw_block b --ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.temperature_data_daily tdd ON str.string_id = tdd.string_id
        AND tdd.bucket BETWEEN in_start_date AND in_end_date
        WHERE b.block_id = in_block_id
        GROUP BY c.cube_id)

       SELECT
       ('Cube '|| LPAD(c.cube_num::TEXT, 2, '0')) as cube_name, 
		t.avg_temp,
       Round(s.avg_soc,0),
		v.voltage_sum,
        c.cube_id
    FROM api.vw_cube c
    LEFT JOIN soc s ON c.cube_id = s.cube_id
    LEFT JOIN tmp t ON c.cube_id = t.cube_id
 	LEFT JOIN vol v ON c.cube_id = v.cube_id
WHERE c.block_id = in_block_id;
END;
$function$
;
