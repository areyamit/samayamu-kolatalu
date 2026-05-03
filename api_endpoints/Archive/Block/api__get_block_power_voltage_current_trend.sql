-- DROP FUNCTION api.get_block_power_voltage_current_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_block_power_voltage_current_trend(in_block_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, voltage_sum numeric, power_sum numeric, current_avg numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
	  
	        SELECT sph.bucket, ROUND(SUM(sph.string_power),2) AS string_power_sum, ROUND(SUM(sph.string_voltage_sum),2) AS string_voltage_sum, ROUND(AVG(sph.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_hourly sph
			JOIN api.vw_string  st ON st.string_id = sph.string_id
			JOIN api.vw_cube  cb ON cb.cube_id = st.cube_id
			JOIN api.vw_block  blk ON blk.block_id = cb.block_id and blk.block_id = in_block_id
	        WHERE
	            sph.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY sph.bucket;
	ELSE
	    RETURN QUERY
	         SELECT spd.bucket, ROUND(SUM(spd.string_power),2) AS string_power_sum, ROUND(SUM(spd.string_voltage_sum),2) AS string_voltage_sum, ROUND(AVG(spd.string_current_avg),2) AS string_current_avg
	        FROM tsdata.string_power_daily spd
			JOIN api.vw_string  st ON st.string_id = spd.string_id
			JOIN api.vw_cube  cb ON cb.cube_id = st.cube_id
			JOIN api.vw_block  blk ON blk.block_id = cb.block_id and blk.block_id = in_block_id
	        WHERE
	            spd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY spd.bucket;
     END IF;
END;
$function$
;
