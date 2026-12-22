{% macro safe_divide(numerator, denominator, precision=4) %}
    round(
        case
            when {{ denominator }} is null or {{ denominator }} = 0 then null
            else ({{ numerator }}::numeric / {{ denominator }}::numeric)
        end,
        {{ precision }}
    )
{% endmacro %}

{% macro pct_change(current_val, prior_val, precision=2) %}
    round(
        case
            when {{ prior_val }} is null or {{ prior_val }} = 0 then null
            else (({{ current_val }} - {{ prior_val }})::numeric / {{ prior_val }}::numeric) * 100.0
        end,
        {{ precision }}
    )
{% endmacro %}
