{#
  Generic test: the listed columns together identify one row.
  Written here rather than importing dbt_utils so the project has no package
  dependencies to resolve in CI.
#}
{% test unique_grain(model, columns) %}
select
    {{ columns | join(', ') }},
    count(*) as row_count
from {{ model }}
group by {{ columns | join(', ') }}
having count(*) > 1
{% endtest %}
