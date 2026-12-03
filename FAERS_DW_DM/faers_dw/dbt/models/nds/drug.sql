-- nds.drug: drugs of the kept reports, only the roles in var role_codes, with generic name
select
    cast(d.primaryid as bigint)                as primaryid,
    try_cast(d.drug_seq as integer)            as drug_seq,
    upper(trim(d.role_cod))                    as role_cod,
    upper(trim(d.drugname))                    as drugname_norm,
    d.drugname                                 as drugname,
    nullif(upper(trim(d.prod_ai)), '')         as prod_ai,
    coalesce(m.generic_name, 'Unknown')        as generic_name,
    coalesce(m.match_status, 'UNMATCHED')      as match_status
from {{ source('staging', 'drug') }} d
join {{ ref('report_base') }} b on b.primaryid = try_cast(d.primaryid as bigint)
left join {{ ref('drug_name_match') }} m on m.drugname_norm = upper(trim(d.drugname))
where upper(trim(d.role_cod)) in ({{ "'" ~ var('role_codes') | join("', '") ~ "'" }})
  and nullif(trim(d.drugname), '') is not null
qualify row_number() over (partition by d.primaryid, d.drug_seq order by d.drugname) = 1
