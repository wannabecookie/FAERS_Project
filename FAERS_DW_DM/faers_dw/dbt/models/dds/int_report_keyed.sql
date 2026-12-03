select b.primaryid, p.patient_key, t.time_key,
       b.patient_age_years, b.patient_age_groups, b.serious_flag, b.death_flag
from {{ ref('report_base') }} b
join {{ ref('dim_patient') }} p on p.sex = b.sex and p.country = b.country
join {{ ref('dim_time') }}    t on t.year = b.year and t.quarter = b.quarter
