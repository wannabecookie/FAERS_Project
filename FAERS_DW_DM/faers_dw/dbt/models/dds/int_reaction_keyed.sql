select r.primaryid, k.reaction_key
from {{ ref('reaction') }} r
join {{ ref('dim_reaction') }} k on k.pt = r.pt
