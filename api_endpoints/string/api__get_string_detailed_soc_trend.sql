DROP FUNCTION IF EXISTS api.get_string_detailed_soc_trend(int4, timestamp, timestamp, varchar);

CREATE OR REPLACE FUNCTION api.get_string_detailed_soc_trend(in_string_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone, in_time_bucket character varying, tz character DEFAULT 'America/New_York'::bpchar)
 RETURNS TABLE(bucket timestamp with time zone, pbu_name text, pbu_pos integer, avg_soc numeric, max_soc numeric, min_soc numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

	IF in_time_bucket = 'minute' then
	-- Check if the time bucket parameter is set to 'minute'
	RETURN QUERY
	with
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,   -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
)
SELECT
    time_bucket_gapfill('5 minutes', dph.bucket,tz),
    sp.pbuname,
	sp.pbu_position,
	-- Access soc array by PBU position index, average across period
    Round(AVG(dph.soc_avg[sp.soc_index]),1) as soc_avg,
	-- Access soc array by PBU position index, maximum across period
	Round(MIN(dph.soc_max[sp.soc_index]),1)  as soc_max,
	-- Access soc array by PBU position index, minimum across period
	Round(MAX(dph.soc_min[sp.soc_index]),1)  as soc_min
FROM
    strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.soc_data_minute_pbu dph
    ON sp.string_id = dph.string_id --filter by string id
    where dph.bucket between in_start_date and in_end_date  --filter by date range
    GROUP BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('5 minutes', dph.bucket,tz),sp.pbu_position,sp.pbuname;

	ELSIF in_time_bucket = 'hourly' then
	-- Check if the time bucket parameter is set to 'hourly'
	RETURN QUERY
	with 
	strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
    SELECT
        string_id,
        gs.series AS soc_index,   -- PBU position index (1-28)
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
		gs.series AS pbu_position
    FROM
        meta.vw_string,
        generate_series(1, 28) AS gs(series)
        WHERE string_id=in_string_id
)
SELECT
    time_bucket_gapfill('1 hour', dph.bucket,tz),
    sp.pbuname,
	sp.pbu_position,
	-- Access soc array by PBU position index, average across period
    Round(AVG(dph.soc_avg[sp.soc_index]),1) as soc_avg,
	-- Access soc array by PBU position index, maximum across period
	Round(MIN(dph.soc_max[sp.soc_index]),1)  as soc_max,
	-- Access soc array by PBU position index, minimum across period
	Round(MAX(dph.soc_min[sp.soc_index]),1)  as soc_min
FROM
    strings_with_pbu sp
	-- Left join preserves all 28 PBUs even with missing measurements
    left join tsdata.soc_data_hourly_pbu dph
    ON sp.string_id = dph.string_id --filter by string id
    where dph.bucket between in_start_date and  in_end_date   --filter by date range
    GROUP BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname  -- Group by time window and PBU attributes
    order BY time_bucket_gapfill('1 hour', dph.bucket,tz),sp.pbu_position,sp.pbuname;


	ELSE
    -- (Triggers for any value other than 'hourly')
	    RETURN QUERY
		with 
		strings_with_pbu as (
	-- Generate PBU position metadata for all 28 positions
		    SELECT
		        string_id,
		        gs.series AS soc_index,   -- PBU position index (1-28)
		        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbuname,   -- Format PBU name with leading zeros (PBU01, PBU02,...)
				gs.series AS pbu_position
		    FROM
		        meta.vw_string,
		        generate_series(1, 28) AS gs(series)
		        WHERE string_id=in_string_id
		)
	SELECT
	    time_bucket_gapfill('1 day', dp.bucket,tz),
	    sp.pbuname,
		sp.pbu_position,
		-- Access soc array by PBU position index, average across period
	    Round(AVG(dp.soc_avg[sp.soc_index]),1) as soc_value,
		-- Access soc array by PBU position index, maximum across period
		Round(MIN(dp.soc_max[sp.soc_index]),1)  as soc_max,
		-- Access soc array by PBU position index, minimum across period
		Round(MAX(dp.soc_min[sp.soc_index]),1)  as soc_min
		
	 
	FROM
	    strings_with_pbu sp
		-- Left join preserves all 28 PBUs even with missing measurements
	    left join tsdata.soc_data_daily_pbu dp --
	    ON sp.string_id = dp.string_id  --filter by string id
	    where dp.bucket between in_start_date and  in_end_date    --filter by date range
	    GROUP BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname  -- Group by time window and PBU attributes
	    order BY time_bucket_gapfill('1 day', dp.bucket,tz),sp.pbu_position,pbuname;
    	        
     END IF;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_detailed_soc_trend(int4, timestamptz, timestamptz, varchar, bpchar) TO customer_role;
