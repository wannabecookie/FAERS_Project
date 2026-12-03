-- singular test: a returned row = a failure.
-- every report in the fact must have the same serious_flag as in nds.report_base
select f.primaryid
from {{ ref('fact_adverse_event') }} f
join {{ ref('report_base') }} b using (primaryid)
where f.serious_flag <> b.serious_flag
limit 10
