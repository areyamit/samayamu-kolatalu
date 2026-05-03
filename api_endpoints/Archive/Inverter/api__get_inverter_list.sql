-- DROP FUNCTION api.get_inverter_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_inverter_list(in_system_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(inverters text, inverter_id integer, no_of_strings bigint, charge_energy numeric, discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
    WITH current_customer_step AS (
        SELECT
            s.string_id, s.avg_duration as avgerage_duration, s.step_type_id, st.description,
            b.block_id, sys.system_id,i.inverter_id
--			, cust.customer_id, cust.customer_name
        FROM
           --api.vw_customer cust
       -- JOIN 
		api.vw_system sys --ON cust.customer_id = sys.customer_id
        LEFT JOIN api.vw_inverter i ON sys.system_id = i.system_id
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.step_daily s ON str.string_id = s.string_id
        AND s.bucket BETWEEN in_start_date AND in_end_date
        LEFT JOIN meta.step_type st ON s.step_type_id = st.step_type_id
        WHERE sys.system_id = in_system_id
    ),
    no_of_strings AS (
        SELECT
           i.inverter_id,
            COUNT( distinct string_id) AS no_of_strings
        FROM
            api.vw_inverter i
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
		where i.system_id = in_system_id
        GROUP BY i.inverter_id
    ),
    duration AS (
        SELECT
            s.inverter_id,
            ROUND(AVG(s.avgerage_duration), 2) AS avgerage_duration
        FROM
            current_customer_step s
        GROUP BY s.inverter_id
    ),
    charge_energy AS (
       SELECT
           i.inverter_id, sum(abs(chr.charging_power)) as charge_energy
        FROM
            --api.vw_customer cust
        --JOIN 
		api.vw_system sys --ON cust.customer_id = sys.customer_id
        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN tsdata.block_data_daily_charging chr ON b.block_id = chr.block_id
        AND chr.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY i.inverter_id
    ),
    discharge_energy AS (
        SELECT
           i.inverter_id, sum(abs(dis.discharging_power)) as discharge_energy
        FROM
            --api.vw_customer cust
        --JOIN 
		api.vw_system sys --ON cust.customer_id = sys.customer_id
        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
        LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN tsdata.block_data_daily_discharging dis ON b.block_id = dis.block_id
        AND dis.bucket BETWEEN in_start_date AND in_end_date
        GROUP BY i.inverter_id
    ),
    soc AS (
        SELECT
            AVG(sd.soc_avg) AS avg_soc,
            i.inverter_id
        FROM
             --api.vw_customer cust
        --JOIN 
		api.vw_system sys --ON cust.customer_id = sys.customer_id
        LEFT JOIN api.vw_inverter  i ON sys.system_id = i.system_id
		LEFT JOIN api.vw_block b ON i.inverter_id = b.inverter_id
        LEFT JOIN api.vw_cube c ON b.block_id = c.block_id
        LEFT JOIN api.vw_string str ON c.cube_id = str.cube_id
        LEFT JOIN tsdata.soc_data_daily_avg sd ON str.string_id = sd.string_id
        AND sd.bucket BETWEEN in_start_date AND in_end_date
        WHERE sys.system_id = in_system_id
        GROUP BY i.inverter_id

    ),
    status AS (
        SELECT DISTINCT ccs.inverter_id,
            CASE WHEN online.inverter_id IS NOT NULL THEN 'online' ELSE 'offline' END AS status
        FROM current_customer_step ccs
        LEFT JOIN (
            SELECT ccs.inverter_id FROM current_customer_step ccs WHERE ccs.description IN ('charge', 'discharge', 'rest')
        ) online ON ccs.inverter_id = online.inverter_id
    )
    SELECT
       ('INV'|| LPAD(i.inverter_num::TEXT, 2, '0')) as inverter,
		i.inverter_id ,
        n.no_of_strings,
        c.charge_energy, 
        d.discharge_energy, 
        ABS(a.avgerage_duration) AS duration_avg, 
        s.avg_soc, 
        st.status
    FROM api.vw_inverter i
    LEFT JOIN no_of_strings n ON  i.inverter_id = n.inverter_id
    LEFT JOIN duration a ON  i.inverter_id = a.inverter_id
    LEFT JOIN charge_energy c ON i.inverter_id = c.inverter_id
    LEFT JOIN discharge_energy d ON i.inverter_id = d.inverter_id
    LEFT JOIN soc s ON i.inverter_id = s.inverter_id
    LEFT JOIN status st ON i.inverter_id = st.inverter_id
    WHERE i.system_id = in_system_id;
END;
$function$
;
