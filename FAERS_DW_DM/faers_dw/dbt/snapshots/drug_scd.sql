{# SCD Type 2 history of the drug-name -> generic-name mapping.
   If the FDA list changes and a name gets a new generic_name or match_status, dbt closes the old row
   (dbt_valid_to is set) and inserts a new row (dbt_valid_from = now). #}
{% snapshot drug_scd %}
{{
    config(
        target_schema='nds',
        unique_key='drug_name',
        strategy='check',
        check_cols=['generic_name', 'match_status']
    )
}}
select drugname_norm as drug_name, generic_name, match_status
from {{ ref('drug_name_match') }}
{% endsnapshot %}
