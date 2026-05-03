-- DROP FUNCTION api.get_inverter_soc_trend(int4, date, date, varchar);

CREATE OR REPLACE FUNCTION api.get_inverter_soc_trend(in_inverter_id integer, in_start_date date, in_end_date date, in_time_bucket character varying)
 RETURNS TABLE(bucket timestamp with time zone, soc_avg numeric, soc_min numeric, soc_max numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
	IF in_time_bucket = 'hourly' then
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MIN(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_hourly_avg bdd
			JOIN api.vw_string  st ON st.string_id = bdd.string_id
			JOIN api.vw_cube  cb ON cb.cube_id = st.cube_id
			JOIN api.vw_block  blk ON blk.block_id = cb.block_id
	        JOIN api.vw_inverter i ON blk.inverter_id = i.inverter_id and i.inverter_id = in_inverter_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY bdd.bucket;
     END IF;

	-- defaults to daily if in_time_bucket is not 'hourly'
	IF in_time_bucket != 'hourly' then
	    RETURN QUERY
	        SELECT bdd.bucket, ROUND(AVG(bdd.soc_avg),1) AS soc_avg, ROUND(MIN(bdd.soc_min),1) AS soc_min, ROUND(MIN(bdd.soc_max),1) AS soc_max
	        FROM tsdata.soc_data_daily_avg bdd
			JOIN api.vw_string  st ON st.string_id = bdd.string_id
			JOIN api.vw_cube  cb ON cb.cube_id = st.cube_id
			JOIN api.vw_block  blk ON blk.block_id = cb.block_id
	        JOIN api.vw_inverter i ON blk.inverter_id = i.inverter_id and i.inverter_id = in_inverter_id
	        WHERE
	            bdd.bucket BETWEEN  in_start_date AND in_end_date
	            
	        GROUP BY bdd.bucket;
     END IF;
END; 
$function$
;
