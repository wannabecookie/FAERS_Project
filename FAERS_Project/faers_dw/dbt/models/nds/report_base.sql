-- nds.report_base: one clean row per REPORT (latest version of each case)
with demo as (
    select
        cast(primaryid as bigint)                    as primaryid,
        cast(caseid as bigint)                       as caseid,
        cast(caseversion as integer)                 as caseversion,
        cast(try_strptime(fda_dt, '%Y%m%d') as date) as fda_dt,
        try_cast(age as double)                      as age_raw,
        upper(trim(age_cod))                         as age_cod,
        upper(trim(sex))                             as sex_raw,
        upper(trim(reporter_country))                as country_raw
    from {{ source('staging', 'demo') }}
    where try_cast(primaryid as bigint) is not null
      and try_cast(caseid as bigint) is not null
),

-- 1) keep only the newest version of every case (this also removes duplicate rows)
latest as (
    select * from demo
    qualify row_number() over (partition by caseid order by caseversion desc, primaryid desc) = 1
),

-- 2) keep only reports whose date is inside the years we load
in_period as (
    select * from latest
    where fda_dt is not null
      and year(fda_dt) in ({{ var('years') | join(', ') }})
),

-- 3) age in years: YR as is, DEC x 10, smaller units (month, week, day, hour) -> 0
age_years as (
    select *,
        case
            when age_raw is null or age_cod is null then null
            when age_cod = 'YR'  then age_raw
            when age_cod = 'DEC' then age_raw * 10
            when age_cod in ('MON', 'WK', 'DY', 'HR') then 0
            else null
        end as age_calc
    from in_period
),

-- 4) outcome flags from the OUTC file
flags as (
    select cast(primaryid as bigint) as primaryid,
           true                      as serious_flag,
           bool_or(upper(trim(outc_cod)) = 'DE') as death_flag
    from {{ source('staging', 'outc') }}
    where upper(trim(outc_cod)) in ('DE', 'LT', 'HO', 'DS', 'CA', 'RI', 'OT')
    group by 1
)

select
    a.primaryid,
    a.caseid,
    a.caseversion,
    a.fda_dt,
    year(a.fda_dt)    as year,
    quarter(a.fda_dt) as quarter,
    case when a.sex_raw in ('M', 'F') then a.sex_raw else 'Unknown' end            as sex,
    coalesce(nullif(a.country_raw, ''), 'Unknown')                                  as country,
    case when a.age_calc between 0 and 120 then cast(floor(a.age_calc) as integer) end as patient_age_years,
    case
        when a.age_calc is null or a.age_calc not between 0 and 120 then 'Unknown'
        when a.age_calc < 1   then 'I'
        when a.age_calc < 12  then 'C'
        when a.age_calc < 19  then 'T'
        when a.age_calc < 60  then 'A'
        else 'E'
    end                                                                             as patient_age_groups,
    coalesce(f.serious_flag, false) as serious_flag,
    coalesce(f.death_flag, false)   as death_flag
from age_years a
left join flags f on f.primaryid = a.primaryid
