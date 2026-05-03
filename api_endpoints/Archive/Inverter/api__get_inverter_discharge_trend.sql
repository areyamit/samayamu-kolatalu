-- DROP FUNCTION api.get_inverter_discharge_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_inverter_discharge_trend(in_inverter_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, total_energy_discharged numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
   
	IF in_time_bucket = 'hourly' then
 		RETURN QUERY
        SELECT bdd.bucket, SUM(bdd.discharging_power) AS total_energy_discharged
        FROM tsdata.block_data_hourly_discharging bdd
		JOIN api.vw_block  blk ON blk.block_id = bdd.block_id
        JOIN api.vw_inverter i ON blk.inverter_id = i.inverter_id
--        JOIN api.vw_system sys ON i.system_id = sys.system_id
--        JOIN api.vw_customer cust ON sys.customer_id = cust.customer_id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date
			AND  i.inverter_id = in_inverter_id
            
        GROUP BY bdd.bucket;
ELSE
 	RETURN QUERY
	SELECT bdd.bucket, SUM(bdd.discharging_power) AS total_energy_discharged
        FROM tsdata.block_data_daily_discharging bdd
		JOIN api.vw_block  blk ON blk.block_id = bdd.block_id
        JOIN api.vw_inverter i ON blk.inverter_id = i.inverter_id
--        JOIN api.vw_system sys ON i.system_id = sys.system_id
--        JOIN api.vw_customer cust ON sys.customer_id = cust.customer_id
        WHERE
            bdd.bucket BETWEEN  in_start_date AND in_end_date
			AND  i.inverter_id = in_inverter_id
            
        GROUP BY bdd.bucket;
      END IF;      
            END;
$function$
;
