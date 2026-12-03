select
    cast(row_number() over (order by year, quarter) as integer) as time_key,
    year, quarter,
    cast('{{ var("run_ts") }}' as timestamp) as create_timestamp,
    cast('{{ var("run_ts") }}' as timestamp) as update_timestamp,
    'FAERS' as source_system_code
from (select distinct year, quarter from {{ ref('report_base') }})
