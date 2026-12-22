with regional as (
    select * from {{ ref('int_regional_housing_pressure') }}
),

aggregated as (
    select
        health_authority,
        report_year,
        count(distinct municipality_id) as municipalities_tracked,
        sum(population_2025) as tracked_population,
        sum(unsheltered_count) as total_unsheltered,
        sum(sheltered_count) as total_sheltered,
        sum(total_unhoused_count) as total_unhoused,
        sum(permanent_shelter_beds) as total_permanent_beds,
        sum(total_seasonal_beds) as total_seasonal_beds,
        sum(permanent_bed_deficit) as total_permanent_bed_deficit,
        round(avg(vacancy_rate_pct)::numeric, 2) as avg_vacancy_rate_pct,
        round(avg(avg_1br_rent_cad)::numeric, 0) as avg_1br_rent_cad
    from regional
    group by health_authority, report_year
)

select
    health_authority || '-' || report_year::text as ha_year_key,
    health_authority,
    report_year,
    municipalities_tracked,
    tracked_population,
    total_unsheltered,
    total_sheltered,
    total_unhoused,
    total_permanent_beds,
    total_seasonal_beds,
    total_permanent_bed_deficit,
    {{ safe_divide('total_unhoused', 'total_permanent_beds', 3) }} as regional_demand_to_perm_bed_ratio,
    {{ safe_divide('total_unsheltered * 100.0', 'total_unhoused', 2) }} as regional_unsheltered_share_pct,
    {{ safe_divide('total_unhoused * 10000.0', 'tracked_population', 2) }} as regional_unhoused_per_10k,
    avg_vacancy_rate_pct,
    avg_1br_rent_cad,
    {{ pct_change(
        'total_unhoused',
        'lag(total_unhoused) over (partition by health_authority order by report_year)',
        2
    ) }} as regional_unhoused_pct_change
from aggregated
order by report_year desc, total_unhoused desc
