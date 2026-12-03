select
    cast(row_number() over (order by pt) as integer) as reaction_key,
    pt,
    cast('{{ var("run_ts") }}' as timestamp) as create_timestamp,
    cast('{{ var("run_ts") }}' as timestamp) as update_timestamp,
    'FAERS' as source_system_code
from (select distinct pt from {{ ref('reaction') }})
