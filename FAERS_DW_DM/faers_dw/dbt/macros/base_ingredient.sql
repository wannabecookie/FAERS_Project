{# base_ingredient(expr): turn an ingredient string into a "base name", so that the same drug written in
   different ways gets the same text.
   - splits combinations on  ;  ,  \   (FDA uses ';', reports use '\')
   - removes salt / ester / hydrate words at the END of each ingredient
       ATORVASTATIN CALCIUM -> ATORVASTATIN,  ZIPRASIDONE MESYLATE -> ZIPRASIDONE
   - removes the 4-letter biologic suffix:  CONCIZUMAB-MTCI -> CONCIZUMAB
   - sorts the ingredients and joins them with '; '
   The salt list is a simple, editable list; it is a heuristic, not a pharmacology database. #}
{% macro base_ingredient(expr) -%}
{%- set salts = 'HYDROCH[A-Z]*|HYDROBR[A-Z]*|HCL|HBR|SODIUM|POTASSIUM|CALCIUM|MAGNESIUM|ZINC|SULFATE|SULPHATE|PHOSPHATE|DIPHOSPHATE|MESYLATE|BESYLATE|ESYLATE|MALEATE|FUMARATE|HEMIFUMARATE|TARTRATE|BITARTRATE|SUCCINATE|ACETATE|CITRATE|BROMIDE|NITRATE|LACTATE|GLUCONATE|MALATE|ASPARTATE|TOSYLATE|OXALATE|PAMOATE|STEARATE|PALMITATE|DECANOATE|ENANTHATE|VALERATE|PROPIONATE|BENZOATE|SALICYLATE|EDISYLATE|CAMSYLATE|MONOHYDRATE|DIHYDRATE|TRIHYDRATE|HYDRATE|ANHYDROUS|DIMEGLUMINE|PROPANEDIOL|TROMETHAMINE|DISOPROXIL|ALAFENAMIDE|MEDOXOMIL' -%}
array_to_string(
    list_sort(list_distinct(list_filter(
        list_transform(
            string_split_regex(upper(trim({{ expr }})), '\s*[;,\\]\s*'),
            _s -> regexp_replace(
                     regexp_replace(trim(_s), '^(.+?)(\s+(' || '{{ salts }}' || '))+$', '\1'),
                     '-[A-Z]{4}$', '')),
        _y -> _y <> ''))),
    '; ')
{%- endmacro %}
