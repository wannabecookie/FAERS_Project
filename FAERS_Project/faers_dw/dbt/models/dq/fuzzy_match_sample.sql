-- dq.fuzzy_match_sample: fuzzy matches with the lowest scores (to check for false matches)
select drugname_norm, matched_fda_name, generic_name, match_score
from {{ ref('drug_name_match') }}
where match_status = 'FUZZY'
order by match_score
limit 200
