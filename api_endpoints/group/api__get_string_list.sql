-- DROP FUNCTION api.get_string_list(int4, date, date);

CREATE OR REPLACE FUNCTION api.get_string_list(in_group_id integer, in_start_date date, in_end_date date)
 RETURNS TABLE(string_name text, string_id integer, avg_soc numeric, sum_voltage numeric, avg_temp numeric)
 LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN QUERY
   -- Base list of strings belonging to the specified group
	with string_list as(
	select vs.string_id,vs.string_num,gl.group_id,gl.system_id 
	from meta.vw_string vs 
	join meta.group_levels gl on vs.group_id=gl.group_id and gl.group_id=in_group_id
	where 
		gl.logical_delete_ind = FALSE
	),
-- Latest temperature readings (last 24h) for each string
temp_latest as(
	select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.temp_avg	,	strlist.string_num	 
	from string_list strlist
	join tsdata.temperature_data_minute tdh   on strlist.string_id=tdh.string_id
	where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
	order by tdh.string_id, tdh.bucket desc  
),
-- Average temperatures per string
temp_data as(
	select Round(avg(tmp.temp_avg),2)  as avg_temp,tmp.string_id,tmp.string_num
	from temp_latest tmp
	group by tmp.string_id,tmp.string_num  -- Individual string aggregates
),
 -- Latest voltage readings (last 24h) for each string
 vol_latest AS (
        SELECT   distinct on (sp.string_id) sp.string_id, sp.bucket ,sp.string_voltage_sum
        FROM  string_list sl
        LEFT JOIN tsdata.string_power_minute  sp ON sl.string_id = sp.string_id
        where sp.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
		order by sp.string_id, sp.bucket desc 
    ),
  -- Latest state-of-charge readings (last 24h) 
   soc_latest as(
	select   distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,tdh.soc_min,tdh.soc_max		 
	from  tsdata.soc_data_minute_avg tdh  
	JOIN string_list sl ON sl.string_id = tdh.string_id
	where tdh.bucket between (NOW() - INTERVAL '1 days' ) and NOW()
	order by tdh.string_id, tdh.bucket desc 
),
-- Average SOC per string
soc_data as(
	select Round(avg(socl.soc_avg),2)  as average_soc,socl.string_id
	from soc_latest socl
	group by socl.string_id
)
-- Final formatted output
    SELECT
       ('String '|| LPAD(vs.string_num::TEXT, 2, '0')) as string_name,
		vs.string_id, 
        s.average_soc,
		Round(v.string_voltage_sum,2) as voltage_sum, 
        Round(t.avg_temp,1) as avg_temp
    from string_list vs
	left join temp_data t on t.string_id=vs.string_id
	left join vol_latest v on vs.string_id=v.string_id
	left join soc_data s on s.string_id=vs.string_id;
END;
$function$
;

GRANT ALL ON FUNCTION api.get_string_list(int4, date, date) TO customer_role;