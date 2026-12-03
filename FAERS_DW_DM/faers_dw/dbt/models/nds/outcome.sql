-- nds.outcome: outcome codes of the kept reports (one row per report and code)
select distinct
    cast(o.primaryid as bigint)  as primaryid,
    upper(trim(o.outc_cod))      as outc_cod
from {{ source('staging', 'outc') }} o
join {{ ref('report_base') }} b on b.primaryid = cast(o.primaryid as bigint)
where upper(trim(o.outc_cod)) in ('DE', 'LT', 'HO', 'DS', 'CA', 'RI', 'OT')
