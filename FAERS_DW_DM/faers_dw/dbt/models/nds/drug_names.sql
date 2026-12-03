-- nds.drug_names: every distinct (cleaned) drug name that we need to match, once.
-- Only drugs with the roles in var role_codes (default PS) of the kept reports.
select
    upper(trim(d.drugname))                         as drugname_norm,
    mode(nullif(upper(trim(d.prod_ai)), ''))        as prod_ai,      -- most common active ingredient
    count(*)                                        as drug_rows
from {{ source('staging', 'drug') }} d
join {{ ref('report_base') }} b on b.primaryid = try_cast(d.primaryid as bigint)
where upper(trim(d.role_cod)) in ({{ "'" ~ var('role_codes') | join("', '") ~ "'" }})
  and nullif(trim(d.drugname), '') is not null
group by 1
