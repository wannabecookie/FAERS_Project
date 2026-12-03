select
    cast(row_number() over (order by sex, country) as integer) as patient_key,
    sex, country,
    cast('{{ var("run_ts") }}' as timestamp) as create_timestamp,
    cast('{{ var("run_ts") }}' as timestamp) as update_timestamp,
    'FAERS' as source_system_code
from (select distinct sex, country from {{ ref('report_base') }})
