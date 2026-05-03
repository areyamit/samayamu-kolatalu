-- DROP FUNCTION api.get_string_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_string_list(in_cube_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(strings text, stringid integer, avg_soc numeric, voltage_sum bigint, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    WITH tmp AS (
        SELECT
            AVG(td.temp_avg) AS avg_tmp,
            str.string_id
        FROM
--            api.vw_customer cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
--		LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
--        LEFT JOIN
		api.vw_cube c --ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.temperature_data_daily td ON str.string_id = td.string_id
        AND td.bucket BETWEEN in_start_date AND in_end_date
        WHERE str.cube_id = in_cube_id
        GROUP BY str.string_id
    ),

 vol AS (
        SELECT
            sum(sp.string_voltage_sum) AS sum_vol,
            str.string_id
        FROM
--            api.vw_customer cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
--		LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
--        LEFT JOIN
		api.vw_cube c --ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.string_power_daily sp ON str.string_id = sp.string_id
        AND sp.bucket BETWEEN in_start_date AND in_end_date
        WHERE str.cube_id = in_cube_id
        GROUP BY str.string_id
    ),
   
    soc AS (
        SELECT
            round(AVG(sd.soc_avg),0) AS avg_soc,
            str.string_id
        FROM
--            api.vw_customer cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
--		LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
--        LEFT JOIN
		api.vw_cube c --ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.soc_data_daily_avg sd ON str.string_id = sd.string_id
        AND sd.bucket BETWEEN in_start_date AND in_end_date
        WHERE str.cube_id = in_cube_id
        GROUP BY str.string_id

    )
    SELECT
       ('String '|| LPAD(str.string_num::TEXT, 2, '0')) as string,
		str.string_id, 
        s.avg_soc,
		v.sum_vol::bigint as voltage_sum, 
        t.avg_tmp
    FROM api.vw_string str
    LEFT JOIN soc s ON str.string_id = s.string_id
	LEFT JOIN tmp t ON str.string_id = t.string_id
	LEFT JOIN vol v ON str.string_id = v.string_id
    WHERE str.cube_id = in_cube_id;
END;
$function$
;
