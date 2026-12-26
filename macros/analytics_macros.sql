{#
  Arguments are wrapped in parentheses before casting. Without them,
  safe_divide('a + b', 'c') expands to  a + b::numeric / c  and silently
  computes the wrong thing, because :: and / bind tighter than +.
#}
{% macro safe_divide(numerator, denominator, precision=4) %}
    round(
        ({{ numerator }})::numeric / nullif(({{ denominator }})::numeric, 0),
        {{ precision }}
    )
{% endmacro %}

{% macro pct_change(current_val, prior_val, precision=2) %}
    round(
        (({{ current_val }}) - ({{ prior_val }}))::numeric
            / nullif(({{ prior_val }})::numeric, 0) * 100.0,
        {{ precision }}
    )
{% endmacro %}

{#
  Compound annual growth rate, in percent. Point-in-Time counts are not annual
  (2020 -> 2023 -> 2025), so raw period-over-period changes are not comparable.
#}
{% macro annualized_pct_change(current_val, prior_val, years, precision=2) %}
    round(
        (
            power(
                ({{ current_val }})::numeric / nullif(({{ prior_val }})::numeric, 0),
                1.0 / nullif(({{ years }})::numeric, 0)
            ) - 1
        ) * 100.0,
        {{ precision }}
    )
{% endmacro %}

{#
  Weighted mean that drops a row from BOTH numerator and denominator when its
  value is null, so a missing input cannot drag the average toward zero.
#}
{% macro weighted_avg(value, weight, precision=2) %}
    round(
        sum(({{ value }}) * ({{ weight }}))::numeric
            / nullif(sum({{ weight }}) filter (where ({{ value }}) is not null), 0)::numeric,
        {{ precision }}
    )
{% endmacro %}
