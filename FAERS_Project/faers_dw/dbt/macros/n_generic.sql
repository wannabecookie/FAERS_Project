{# n_generic(candidates, shortest): 1 if all candidate generic names are the SAME drug, else 2 (AMBIGUOUS).
   A candidate counts as the same drug as the shortest name if ANY rule is true:
     (a) identical
     (b) it is the shortest name + extra words, and is not a combination (no ';' or ',')   [old rule]
     (c) same base ingredient list (salts, typos in salt word, ',' vs ';' vs spaces, -XXXX suffix ignored) #}
{% macro n_generic(candidates, shortest) -%}
case when list_bool_and(list_transform({{ candidates }},
         _c -> _c = {{ shortest }}
               or (starts_with(_c, {{ shortest }} || ' ') and not contains(_c, ';') and not contains(_c, ','))
               or regexp_replace({{ base_ingredient('_c') }}, '[^A-Z0-9-]', '', 'g')
                = regexp_replace({{ base_ingredient(shortest) }}, '[^A-Z0-9-]', '', 'g')))
     then 1 else 2 end
{%- endmacro %}