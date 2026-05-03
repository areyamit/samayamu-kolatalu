-- DROP FUNCTION api.get_block_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_block_list(in_inverter_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(blocks text, blockid integer, no_of_strings bigint, charge_energy numeric, discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    WITH current_customer_step AS (
        SELECT
            s.string_id, s.duration, s.step_type_id, st.description,
            b.block_id, i.inverter_id
            --,sys.system_id,cust.customer_id, cust.customer_name
        FROM
--           api.vw_customer cust
--        JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN 
		api.vw_inverter i --ON sys.system_id = i.system_id
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.step s ON str.string_id = s.string_id
        AND s.clock_time BETWEEN in_start_date AND in_end_date
        LEFT JOIN meta.step_type st ON s.step_type_id = st.step_type_id
        WHERE i.inverter_id = in_inverter_id
    ),
    no_of_strings AS (
        SELECT
           b.block_id,
            COUNT( distinct string_id) AS no_of_strings
        FROM
            api.vw_inverter i
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
		where i.inverter_id = in_inverter_id
        GROUP BY b.block_id
    ),
    avg_duration AS (
        SELECT
            block_id,
            ROUND(AVG(duration), 2) AS avg_duration
        FROM
            current_customer_step
        GROUP BY block_id
    ),
    charge_energy AS (
       SELECT
           b.block_id, sum(abs(chr.charging_power)) as charge_energy
        FROM
--            api.vw_customer cust
--        JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN 

		api.vw_inverter  i --ON sys.system_id = i.system_id
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN tsdata.block_data_daily_charging chr ON b.block_id = chr.block_id
        AND chr.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY b.block_id
    ),
    discharge_energy AS (
        SELECT
           b.block_id, sum(abs(dis.discharging_power)) as discharge_energy
        FROM
--            api.vw_customer cust
--        JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN 
		api.vw_inverter  i --ON sys.system_id = i.system_id
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN tsdata.block_data_daily_discharging dis ON b.block_id = dis.block_id
        AND dis.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY b.block_id
    ),
    soc AS (
        SELECT
            AVG(sd.soc_avg) AS avg_soc,
            b.block_id
        FROM
--            api.vw_customer  cust
--         JOIN api.vw_system sys ON cust.customer_id = sys.customer_id
--        LEFT JOIN 
		api.vw_inverter  i --ON sys.system_id = i.system_id
		LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.soc_data_daily_avg sd ON str.string_id = sd.string_id
        AND sd.bucket BETWEEN in_start_date AND in_end_date
        WHERE i.inverter_id = in_inverter_id
        GROUP BY b.block_id

    ),
    status AS (
        SELECT DISTINCT ccs.block_id,
            CASE WHEN online.block_id IS NOT NULL THEN 'online' ELSE 'offline' END AS status
        FROM current_customer_step ccs
        LEFT JOIN (
            SELECT block_id FROM current_customer_step ccs WHERE ccs.description IN ('charge', 'discharge', 'rest')
        ) online ON ccs.block_id = online.block_id
    )
    SELECT
       ('Block'||LPAD(b.block_num::TEXT, 2, '0')) as block, 
		b.block_id,
        n.no_of_strings,
        c.charge_energy, 
        d.discharge_energy, 
        round(ABS(a.avg_duration),1) AS avg_duration, 
        round(s.avg_soc,0) as avg_soc, 
        st.status
    FROM api.vw_block b
    FULL OUTER JOIN no_of_strings n ON  b.block_id = n.block_id
    FULL OUTER JOIN avg_duration a ON  b.block_id = a.block_id
    FULL OUTER JOIN charge_energy c ON b.block_id= c.block_id
    FULL OUTER JOIN discharge_energy d ON b.block_id = d.block_id
    FULL OUTER JOIN soc s ON b.block_id = s.block_id
    FULL OUTER JOIN status st ON b.block_id = st.block_id
    WHERE b.inverter_id = in_inverter_id;
END;
$function$
;
