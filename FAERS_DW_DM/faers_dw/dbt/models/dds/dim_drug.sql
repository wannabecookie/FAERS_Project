-- dim_drug (SCD Type 2): one row per drug name and version of its generic-name mapping
select
    cast(row_number() over (order by drug_name, dbt_valid_from) as integer) as drug_key,
    drug_name,
    generic_name,
    match_status,
    cast(dbt_valid_from as timestamp)                                       as effective_timestamp,
    coalesce(cast(dbt_valid_to as timestamp), timestamp '9999-12-31 00:00:00') as expiry_timestamp,
    dbt_valid_to is null                                                    as is_current,
    cast('{{ var("run_ts") }}' as timestamp) as create_timestamp,
    cast('{{ var("run_ts") }}' as timestamp) as update_timestamp,
    'FAERS' as source_system_code
from {{ ref('drug_scd') }}
