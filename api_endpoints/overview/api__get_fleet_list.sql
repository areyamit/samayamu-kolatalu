-- DROP FUNCTION api.get_fleet_list(timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_fleet_list(in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(customer_id integer, customer_name text, system_id integer, system_name text, sys_latitude double precision, sys_longitude double precision, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Base list of strings with their parent system and customer
with string_list as(
		select str.string_id,s.system_id,s.customer_id,s.system_name
		from meta.vw_string str
 		JOIN meta.vw_system s ON str.system_id =s.system_id
),
 -- Latest SOC (State of Charge) readings from previous 24 hours
soc_data as (
		select distinct on (tdh.string_id) tdh.string_id, tdh.bucket , tdh.soc_avg,sl.system_id
		from string_list sl
		join tsdata.soc_data_minute_avg tdh   on sl.string_id=tdh.string_id
		where tdh.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
		order by tdh.string_id, tdh.bucket desc
),
-- System-level SOC averages
agg_soc_data as (
		select socd.system_id,Round(avg(socd.soc_avg),2)  as avg_soc
		from soc_data socd
		group by socd.system_id
),
-- Energy step data aggregated to kWh
step_data as (
		select  stl.system_id,stl.customer_id,stl.system_name,
			sum(CASE WHEN sd.step_type_id=3  THEN sd.energy_sum ELSE 0 END)::numeric AS global_discharge_energy,
			sum(CASE WHEN sd.step_type_id=2 THEN sd.energy_sum ELSE 0 END)::numeric AS global_charge_energy,
			Round(avg(sd.avg_duration),2)::numeric AS avg_duration
		from  string_list stl
		join tsdata.step_hourly sd on stl.string_id=sd.string_id
		--JOIN meta.step_types styp ON sd.step_type_id = styp.step_type_id
		where sd.bucket between in_start_date AND in_end_date
		group by stl.system_id,stl.customer_id,stl.system_name
),
-- Latest data readings for status determination (data in last 15 minutes)
string_latest as (
		select distinct on (spmm.string_id) spmm.string_id, spmm.bucket,spmm.string_current_avg,strl.system_id
		from string_list strl
		join tsdata.string_power_minute spmm   on strl.string_id=spmm.string_id
		where spmm.bucket between (NOW() - INTERVAL '1 days' ) AND NOW()
		order by spmm.string_id, spmm.bucket desc
),
-- System status based on data availability (data in last 15 minutes)
system_status AS (
    	SELECT strl.system_id,
				CASE
            WHEN MAX(strl.bucket) >= (NOW() - INTERVAL '15 minutes') THEN 'online'  -- Data received in last 15 minutes
            ELSE 'Offline'   -- No data in last 15 minutes
        END AS status
    	FROM string_latest strl
    	GROUP BY strl.system_id
)
-- Final aggregation with customer context
select vc.customer_id,vc.customer_name,vs.system_id,vs.system_name,vs.location_lat,vs.location_long,round(std.global_charge_energy,2),round(std.global_discharge_energy,2),std.avg_duration ,soc.avg_soc, ss.status
from meta.vw_customer vc
join meta.vw_system vs on vs.customer_id=vc.customer_id
left join step_data std on std.system_id=vs.system_id
left join system_status ss on vs.system_id=ss.system_id
left join agg_soc_data soc on vs.system_id=soc.system_id;
END;
$function$
;



GRANT ALL ON FUNCTION api.get_fleet_list(timestamptz, timestamptz) TO customer_role;