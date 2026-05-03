-- DROP FUNCTION api.get_pbu_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_pbu_list(in_string_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(string_id integer, pbu_pos integer, pbu_name text, avg_soc numeric, sum_voltage numeric, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- [JWT-GRANULARITY] Check via helper function
    IF NOT api.has_full_access() THEN
        RETURN;
    END IF;

    RETURN QUERY
-- Define a Common Table Expression (CTE) to generate PBU names and positions for each string
with strings_with_pbu as (
    SELECT
        vs.string_id,
        gs.series AS soc_index,    -- Index to reference SOC/voltage/temperature array positions
        concat('PBU', LPAD(gs.series::text, 2, '0')) AS pbu_name,   -- Generate PBU name (e.g., PBU01, PBU02)
		gs.series AS pbu_position  -- Numerical position of the PBU
    FROM
        meta.vw_string vs,
        generate_series(1, 28) AS gs(series)  -- Generate 28 PBUs per string
        WHERE vs.string_id=in_string_id    -- Input parameter: specific string ID
),
-- CTE to get latest State of Charge (SOC) values for each PBU in the last 24 hours
pbu_daily_soc as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.soc_avg[sp.soc_index] as soc_value,  -- Get SOC value using array index
    bucket
FROM
    strings_with_pbu sp
    left join tsdata.soc_data_minute_pbu dp
    ON sp.string_id = dp.string_id
    AND bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC  -- Get most recent record
),
-- CTE to get latest voltage values for each PBU in the last 24 hours
pbu_daily_vol as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.voltage_avg[sp.soc_index] as voltage_sum, -- Get voltage value using array index
    bucket
FROM
    strings_with_pbu sp
    left join tsdata.voltage_data_minute_pbu dp
    ON sp.string_id = dp.string_id
    AND bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC
),
-- CTE to get latest temperature values for each PBU in the last 24 hours
pbu_daily_tmp as (
SELECT DISTINCT ON (sp.string_id, sp.pbu_name)
     sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
    dp.temp_avg[sp.soc_index] as temp_avg_value,  -- Get temperature value using array index
    bucket
FROM strings_with_pbu sp
    left join
    tsdata.temperature_data_minute_pbu dp
   ON sp.string_id = dp.string_id
   AND bucket BETWEEN (NOW() - INTERVAL '1 days' ) AND NOW()
	ORDER BY sp.string_id, sp.pbu_name, dp.bucket DESC
),
-- Combine all metrics into a single dataset
pbu_list as(
SELECT

    sp.string_id,
    sp.pbu_name,
	sp.pbu_position,
   pd.soc_value as soc_avg_value,
    v.voltage_sum as voltage_sum_value,
    pt.temp_avg_value as temp_avg_value
FROM
    strings_with_pbu sp
    LEFT JOIN
    pbu_daily_soc pd
    ON sp.string_id = pd.string_id
    AND sp.pbu_name = pd.pbu_name
     LEFT join pbu_daily_vol v on sp.string_id = v.string_id 
     and  sp.pbu_name= v.pbu_name 
     --and pd.bucket=v.bucket
    LEFT join pbu_daily_tmp pt on sp.string_id = pt.string_id 
    and  sp.pbu_name= pt.pbu_name 
    --and pd.bucket=pt.bucket 
    )
-- Final aggregated output
SELECT pl.string_id,pl.pbu_position,pl.pbu_name,
 ROUND(avg(pl.soc_avg_value),1) as soc_avg,
    Round(avg(pl.voltage_sum_value),1) as sum_voltage,
    ROUND(avg(pl.temp_avg_value),1) as temp_avgerage
	from  pbu_list pl 
    
group by pl.string_id,pl.pbu_position,pl.pbu_name
order by pl.string_id,pl.pbu_position,pl.pbu_name;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_pbu_list(int4, date, date) TO customer_role;