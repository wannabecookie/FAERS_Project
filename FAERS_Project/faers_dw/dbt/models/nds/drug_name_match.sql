-- nds.drug_name_match: reported drug name -> generic name
-- order: EXACT -> PROD_AI (active ingredient written in the report) -> FUZZY (similar spelling) -> UNMATCHED
with names as (
    select drugname_norm, prod_ai from {{ ref('drug_names') }}
),

fda as (        -- FDA product list: brand name -> generic name (active ingredient)
    select distinct
        upper(trim(drugname))         as fda_name,
        upper(trim(activeingredient)) as generic_name
    from {{ source('staging', 'fda_product') }}
    where nullif(trim(drugname), '') is not null
      and nullif(trim(activeingredient), '') is not null
),
ai as (select distinct generic_name from fda),

-- 1) exact match on the cleaned names
--    One brand name can have several generic names that are the same drug in different salt forms
--    (TERBINAFINE / TERBINAFINE HYDROCHLORIDE). We keep the shortest name (the base drug).
exact_agg as (
    select n.drugname_norm,
           min_by(f.generic_name, length(f.generic_name)) as shortest,
           list(distinct f.generic_name)                  as candidates,
           min(f.fda_name)                                as matched_fda_name
    from names n
    join fda f on f.fda_name = n.drugname_norm
    group by 1
),
exact as (
    select drugname_norm,
           shortest                                    as generic_name,
           {{ n_generic('candidates', 'shortest') }}   as n_generic,
           matched_fda_name
    from exact_agg
),
todo1 as (
    select n.* from names n
    left join exact e using (drugname_norm)
    where e.drugname_norm is null
),

-- 2) active ingredient written in the report (prod_ai) equals a generic name in the FDA list
prod_ai_match as (
    select t.drugname_norm, a.generic_name
    from todo1 t
    join ai a on a.generic_name = t.prod_ai
),
todo2 as (
    select t.* from todo1 t
    left join prod_ai_match p using (drugname_norm)
    where p.drugname_norm is null
),

-- 3) fuzzy match for the rest, with "blocking": same first letter, length differs by at most 15%
cand as (
    select t.drugname_norm, f.fda_name, f.generic_name,
           1 - levenshtein(t.drugname_norm, f.fda_name)::double
               / greatest(length(t.drugname_norm), length(f.fda_name)) as score
    from todo2 t
    join fda f
      on left(t.drugname_norm, 1) = left(f.fda_name, 1)
     and abs(length(t.drugname_norm) - length(f.fda_name))
         <= 0.15 * greatest(length(t.drugname_norm), length(f.fda_name))
),
best as (
    select drugname_norm, max(score) as score
    from cand group by 1
    having max(score) >= {{ var('fuzzy_threshold') }}
),
fuzzy_agg as (
    select c.drugname_norm,
           min_by(c.generic_name, length(c.generic_name)) as shortest,
           list(distinct c.generic_name)                  as candidates,
           min(c.fda_name)                                as matched_fda_name,
           b.score
    from cand c
    join best b on b.drugname_norm = c.drugname_norm and c.score = b.score
    group by c.drugname_norm, b.score
),
fuzzy as (
    select drugname_norm,
           shortest                                    as generic_name,
           {{ n_generic('candidates', 'shortest') }}   as n_generic,
           matched_fda_name,
           score
    from fuzzy_agg
)

select drugname_norm, generic_name,
       case when n_generic > 1 then 'AMBIGUOUS' else 'EXACT' end as match_status,
       matched_fda_name, cast(1.0 as double) as match_score
from exact
union all
select drugname_norm, generic_name, 'PROD_AI', null, null
from prod_ai_match
union all
select drugname_norm, generic_name,
       case when n_generic > 1 then 'AMBIGUOUS' else 'FUZZY' end,
       matched_fda_name, score
from fuzzy
union all
select t.drugname_norm, 'Unknown', 'UNMATCHED', null, null
from todo2 t
left join fuzzy z using (drugname_norm)
where z.drugname_norm is null