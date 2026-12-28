-- Grain: one row per municipality per Point-in-Time (PIT) count year.
--
-- The PIT count is the spine. Every other source is LEFT joined to it, so a
-- missing rent or shelter row leaves visible NULLs that not_null tests catch.
-- With inner joins the whole municipality-year vanished and every test passed.

with municipalities as (
    select * from {{ ref('stg_bc_municipalities') }}
),

counts as (
    select * from {{ ref('stg_homeless_counts') }}
),

shelters as (
    select * from {{ ref('stg_shelter_capacity') }}
),

rentals as (
    select * from {{ ref('stg_rental_vacancy') }}
),

joined as (
    select
        c.count_id,
        c.municipality_id,
        m.municipality_name,
        m.health_authority,
        m.is_fraser_valley,
        m.population_2025,
        c.report_year,
        c.period_start,
        c.period_end,
        c.unsheltered_count,
        c.sheltered_count,
        c.total_unhoused_count,
        s.permanent_shelter_beds,
        s.winter_extreme_weather_beds,
        s.total_seasonal_beds,
        r.vacancy_rate_pct,
        r.avg_1br_rent_cad
    from counts c
    left join municipalities m
        on c.municipality_id = m.municipality_id
    left join shelters s
        on c.municipality_id = s.municipality_id
        and c.report_year = s.report_year
    left join rentals r
        on c.municipality_id = r.municipality_id
        and c.report_year = r.report_year
),

windowed as (
    select
        *,
        lag(total_unhoused_count) over municipality_history as prior_period_unhoused_count,
        lag(avg_1br_rent_cad) over municipality_history as prior_period_1br_rent_cad,
        report_year - lag(report_year) over municipality_history as years_since_prior_count,
        round(avg(total_unhoused_count) over trailing_3_counts, 1) as rolling_3_period_avg_unhoused,
        count(*) over trailing_3_counts as periods_in_rolling_avg
    from joined
    window
        municipality_history as (partition by municipality_id order by report_year),
        trailing_3_counts as (
            partition by municipality_id
            order by report_year
            rows between 2 preceding and current row
        )
)

select
    count_id,
    municipality_id,
    municipality_name,
    health_authority,
    is_fraser_valley,
    population_2025,
    report_year,
    period_start,
    period_end,
    unsheltered_count,
    sheltered_count,
    total_unhoused_count,
    prior_period_unhoused_count,
    years_since_prior_count,
    {{ pct_change('total_unhoused_count', 'prior_period_unhoused_count') }}
        as unhoused_pct_change_vs_prior,
    {{ annualized_pct_change('total_unhoused_count', 'prior_period_unhoused_count', 'years_since_prior_count') }}
        as unhoused_annualized_pct_change,
    rolling_3_period_avg_unhoused,
    periods_in_rolling_avg,
    permanent_shelter_beds,
    winter_extreme_weather_beds,
    total_seasonal_beds,
    -- CASE, not a bare GREATEST: Postgres GREATEST ignores NULLs, so
    -- greatest(NULL, 0) = 0 would report "no deficit" when capacity is unknown.
    case
        when permanent_shelter_beds is not null
            then greatest(total_unhoused_count - permanent_shelter_beds, 0)
    end as permanent_bed_deficit,
    {{ safe_divide('total_unhoused_count', 'permanent_shelter_beds', 3) }}
        as demand_to_perm_bed_ratio,
    {{ safe_divide('unsheltered_count * 100', 'total_unhoused_count', 2) }}
        as unsheltered_share_pct,
    -- Fixed 2025 denominator for every year, and named so nobody mistakes it
    -- for a true annual rate. Growth here reflects counts, not population.
    {{ safe_divide('total_unhoused_count * 10000', 'population_2025', 2) }}
        as unhoused_per_10k_2025_pop,
    vacancy_rate_pct,
    avg_1br_rent_cad,
    {{ pct_change('avg_1br_rent_cad', 'prior_period_1br_rent_cad') }}
        as rent_pct_change_vs_prior,
    {{ annualized_pct_change('avg_1br_rent_cad', 'prior_period_1br_rent_cad', 'years_since_prior_count') }}
        as rent_annualized_pct_change
from windowed
