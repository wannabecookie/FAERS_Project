select d.primaryid, d.drug_seq, k.drug_key
from {{ ref('drug') }} d
join {{ ref('dim_drug') }} k on k.drug_name = d.drugname_norm and k.is_current
