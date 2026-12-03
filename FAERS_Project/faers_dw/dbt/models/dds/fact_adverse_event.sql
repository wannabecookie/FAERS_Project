-- fact: one row per report x drug x reaction.
-- Built in var fact_chunks parts (by primaryid). Part 0 is run with --full-refresh (recreates the table),
-- the other parts are appended (incremental).
{{ config(materialized='incremental') }}

select
    d.primaryid,
    d.drug_key,
    r.patient_key,
    r.time_key,
    x.reaction_key,
    1 as case_count,
    r.patient_age_years,
    r.patient_age_groups,
    r.serious_flag,
    r.death_flag,
    cast('{{ var("run_ts") }}' as timestamp) as create_timestamp,
    cast('{{ var("run_ts") }}' as timestamp) as update_timestamp,
    'FAERS' as source_system_code
from {{ ref('int_drug_keyed') }} d
join {{ ref('int_reaction_keyed') }} x using (primaryid)
join {{ ref('int_report_keyed') }}   r using (primaryid)
where d.primaryid % {{ var('fact_chunks') }} = {{ var('fact_chunk') }}
