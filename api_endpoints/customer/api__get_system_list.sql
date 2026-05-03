-- DROP FUNCTION api.get_system_list(int4, timestamptz, timestamptz);

CREATE OR REPLACE FUNCTION api.get_system_list(in_customer_id integer, in_start_date timestamp with time zone, in_end_date timestamp with time zone)
 RETURNS TABLE(customer_name text, system_id integer, system_name text, count_string bigint, sum_charge_energy numeric, sum_discharge_energy numeric, avg_duration numeric, avg_soc numeric, status text)
 LANGUAGE plpgsql
AS $function$
BEGIN

RETURN QUERY

with string_list as (
    select str.string_id,s.system_id,s.customer_id,s.system_name
    from meta.strings str
    join meta.vw_system s on str.system_id = s.system_id
    where s.customer_id = in_customer_id
),

soc_data as (
    select distinct on (tdh.string_id)
        tdh.string_id,
        tdh.bucket,
        tdh.soc_avg,
        tdh.soc_min,
        tdh.soc_max,
        sl.system_id
    from string_list sl
    join tsdata.soc_data_minute_avg tdh
        on sl.string_id = tdh.string_id
    where tdh.bucket between (NOW() - INTERVAL '1 days') AND NOW()
    order by tdh.string_id, tdh.bucket desc
),

str_count as (
    select count(s.*)::bigint as string_count, s.system_id
    from string_list s
    group by s.system_id
),

agg_soc_data as (
    select socd.system_id, round(avg(socd.soc_avg),2) as avg_soc
    from soc_data socd
    group by socd.system_id
),

/* Energy still from step tables */
step_data as (
    select
        stl.system_id,
        stl.customer_id,
        stl.system_name,
        (sum(case when sd.step_type_id=3 then sd.energy_sum else 0 end))::numeric as global_discharge_energy,
        (sum(case when sd.step_type_id=2 then sd.energy_sum else 0 end))::numeric as global_charge_energy
    from string_list stl
    join tsdata.step_hourly sd
        on stl.string_id = sd.string_id
    where sd.bucket between in_start_date and in_end_date
    group by stl.system_id,stl.customer_id,stl.system_name
),

/* NEW: duration from system_cycle */
cycle_data as (
    select
        sc.system_id,
        round(avg(sc.total_discharge_duration),2)::numeric as avg_duration
    from tsdata.system_cycle sc
    where sc.completed = TRUE
      and sc.start_time between in_start_date and in_end_date
    group by sc.system_id
),

string_latest as (
    select distinct on (spm.string_id)
        spm.string_id,
        spm.string_current_avg,
        spm.bucket,
        sls.system_id
    from tsdata.string_power_minute spm
    join string_list sls on sls.string_id = spm.string_id
    where spm.bucket between (NOW() - INTERVAL '1 days') AND NOW()
    order by spm.string_id, spm.bucket desc
),

system_status as (
    select
        stl.system_id,
        case
            when max(stl.bucket) >= (NOW() - INTERVAL '15 minutes') then 'online'
            else 'Offline'
        end as status
    from string_latest stl
    group by stl.system_id
)

select
    vc.customer_name,
    sys.system_id,
    sys.system_name,
    coalesce(strc.string_count,0),
    round(coalesce(sd.global_charge_energy,0),2),
    round(coalesce(sd.global_discharge_energy,0),2),
    round(coalesce(cd.avg_duration,0),2),
    round(coalesce(soc.avg_soc,0),2),
    coalesce(ss.status,'Offline')

from meta.vw_system sys
join meta.vw_customer vc on vc.customer_id = sys.customer_id
left join step_data sd on sd.system_id = sys.system_id
left join cycle_data cd on cd.system_id = sys.system_id
left join system_status ss on ss.system_id = sys.system_id
left join agg_soc_data soc on soc.system_id = sys.system_id
left join str_count strc on strc.system_id = sys.system_id

where sys.customer_id = in_customer_id;

END;
$function$
;


GRANT ALL ON FUNCTION api.get_system_list(int4, timestamptz, timestamptz) TO customer_role;