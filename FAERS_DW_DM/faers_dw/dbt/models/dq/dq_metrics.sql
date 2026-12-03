-- dq.dq_metrics: long table (step, table_name, column_name, metric, value)
with row_counts as (
    select 'staging' as step, 'demo' as table_name, null as column_name, 'row_count' as metric, count(*)::double as value from {{ source('staging','demo') }}
    union all select 'staging','drug',null,'row_count',count(*) from {{ source('staging','drug') }}
    union all select 'staging','reac',null,'row_count',count(*) from {{ source('staging','reac') }}
    union all select 'staging','outc',null,'row_count',count(*) from {{ source('staging','outc') }}
    union all select 'nds','report_base',null,'row_count',count(*) from {{ ref('report_base') }}
    union all select 'nds','drug',null,'row_count',count(*) from {{ ref('drug') }}
    union all select 'nds','reaction',null,'row_count',count(*) from {{ ref('reaction') }}
    union all select 'nds','outcome',null,'row_count',count(*) from {{ ref('outcome') }}
    union all select 'dds','fact_adverse_event',null,'row_count',count(*) from {{ ref('fact_adverse_event') }}
    union all select 'dds','dim_drug',null,'row_count',count(*) from {{ ref('dim_drug') }}
    union all select 'dds','dim_reaction',null,'row_count',count(*) from {{ ref('dim_reaction') }}
    union all select 'dds','dim_patient',null,'row_count',count(*) from {{ ref('dim_patient') }}
    union all select 'dds','dim_time',null,'row_count',count(*) from {{ ref('dim_time') }}
),
before_after as (
    select 'staging', 'demo', 'sex', 'sex_not_m_f',
           count(*) filter (where upper(trim(sex)) not in ('M','F') or sex is null)::double
    from {{ source('staging','demo') }}
    union all select 'staging','demo','age','age_null', count(*) filter (where try_cast(age as double) is null)::double from {{ source('staging','demo') }}
    union all select 'nds','report_base','sex','imputed_unknown', count(*) filter (where sex = 'Unknown')::double from {{ ref('report_base') }}
    union all select 'nds','report_base','patient_age_years','age_null', count(*) filter (where patient_age_years is null)::double from {{ ref('report_base') }}
    union all select 'nds','report_base','country','imputed_unknown', count(*) filter (where country = 'Unknown')::double from {{ ref('report_base') }}
),
match_status as (
    select 'nds', 'drug', match_status, 'rows', count(*)::double from {{ ref('drug') }} group by match_status
    union all
    select 'nds', 'drug_name_match', match_status, 'distinct_names', count(*)::double from {{ ref('drug_name_match') }} group by match_status
)
select * from row_counts
union all select * from before_after
union all select * from match_status
