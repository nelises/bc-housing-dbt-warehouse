-- Enforces strict period-boundary integrity so records from one reporting year
-- never bleed into another reporting cycle.
select
    count_id,
    municipality_id,
    report_year,
    period_start,
    period_end
from {{ ref('stg_homeless_counts') }}
where period_start > period_end
   or extract(year from period_start) <> report_year
   or extract(year from period_end) <> report_year
