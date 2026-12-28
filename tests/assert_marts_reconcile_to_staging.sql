-- People counted in staging must equal people reported in the mart, per year.
-- This catches BOTH failure directions of a bad join: rows lost and rows
-- duplicated by fan-out. FULL JOIN so a year missing from one side also fails.
with staged as (
    select report_year, sum(total_unhoused_count) as people
    from {{ ref('stg_homeless_counts') }}
    group by report_year
),

reported as (
    select report_year, sum(total_unhoused) as people
    from {{ ref('mart_health_authority_housing_kpis') }}
    group by report_year
)

select
    report_year,
    staged.people as staged_people,
    reported.people as reported_people
from staged
full join reported using (report_year)
where staged.people is distinct from reported.people
