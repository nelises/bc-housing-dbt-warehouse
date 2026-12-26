-- Grain: one row per Health Authority per PIT count year.
-- Coverage: TRACKED MUNICIPALITIES ONLY. Four of the five Health Authorities
-- are represented by a single city, so these are not authority-wide totals.

with regional as (
    select * from {{ ref('int_regional_housing_pressure') }}
),

aggregated as (
    select
        health_authority,
        report_year,
        count(distinct municipality_id) as municipalities_tracked,
        sum(population_2025) as tracked_population_2025,
        sum(unsheltered_count) as total_unsheltered,
        sum(sheltered_count) as total_sheltered,
        sum(total_unhoused_count) as total_unhoused,
        sum(permanent_shelter_beds) as total_permanent_beds,
        sum(total_seasonal_beds) as total_seasonal_beds,
        -- Sum of local deficits. A surplus in one city does not cancel a
        -- shortage in another, because people cannot use a bed 60 km away.
        sum(permanent_bed_deficit) as total_permanent_bed_deficit,
        -- Population is a stand-in weight: the right one is each city's count
        -- of rental units, which the current sources do not include.
        {{ weighted_avg('vacancy_rate_pct', 'population_2025', 2) }}
            as pop_weighted_vacancy_rate_pct,
        {{ weighted_avg('avg_1br_rent_cad', 'population_2025', 0) }}
            as pop_weighted_1br_rent_cad
    from regional
    group by health_authority, report_year
),

with_prior as (
    select
        *,
        lag(total_unhoused) over authority_history as prior_total_unhoused,
        lag(municipalities_tracked) over authority_history as prior_municipalities_tracked,
        report_year - lag(report_year) over authority_history as years_since_prior_count
    from aggregated
    window authority_history as (partition by health_authority order by report_year)
)

select
    health_authority || '-' || report_year::text as ha_year_key,
    health_authority,
    report_year,
    municipalities_tracked,
    tracked_population_2025,
    total_unsheltered,
    total_sheltered,
    total_unhoused,
    total_permanent_beds,
    total_seasonal_beds,
    total_permanent_bed_deficit,
    {{ safe_divide('total_unhoused', 'total_permanent_beds', 3) }}
        as regional_demand_to_perm_bed_ratio,
    {{ safe_divide('total_unsheltered * 100', 'total_unhoused', 2) }}
        as regional_unsheltered_share_pct,
    {{ safe_divide('total_unhoused * 10000', 'tracked_population_2025', 2) }}
        as regional_unhoused_per_10k_2025_pop,
    pop_weighted_vacancy_rate_pct,
    pop_weighted_1br_rent_cad,
    -- Only compare like with like: if a city joined or left the panel, the
    -- change would measure coverage, not homelessness.
    case
        when municipalities_tracked = prior_municipalities_tracked
            then {{ annualized_pct_change('total_unhoused', 'prior_total_unhoused', 'years_since_prior_count') }}
    end as regional_unhoused_annualized_pct_change
from with_prior
