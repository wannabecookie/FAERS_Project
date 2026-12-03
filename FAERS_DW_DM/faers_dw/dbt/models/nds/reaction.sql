-- nds.reaction: MedDRA preferred terms of the kept reports (one row per report and term)
select distinct
    cast(r.primaryid as bigint) as primaryid,
    trim(r.pt)                  as pt
from {{ source('staging', 'reac') }} r
join {{ ref('report_base') }} b on b.primaryid = cast(r.primaryid as bigint)
where nullif(trim(r.pt), '') is not null
