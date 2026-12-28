-- Grain: one row per Fraser Valley municipality per PIT count year.
-- Tier thresholds are project variables (dbt_project.yml): they are policy
-- choices, so changing one should be a reviewed config diff, not a SQL edit.

with regional as (
    select * from {{ ref('int_regional_housing_pressure') }}
    where is_fraser_valley
)

select
    count_id as fraser_valley_record_key,
    municipality_id,
    municipality_name,
    health_authority,
    report_year,
    total_unhoused_count,
    unsheltered_count,
    unsheltered_share_pct,
    unhoused_pct_change_vs_prior,
    unhoused_annualized_pct_change,
    unhoused_per_10k_2025_pop,
    permanent_shelter_beds,
    winter_extreme_weather_beds,
    permanent_bed_deficit,
    demand_to_perm_bed_ratio,
    vacancy_rate_pct,
    avg_1br_rent_cad,
    rent_pct_change_vs_prior,
    rent_annualized_pct_change,
    case
        -- Must come first: comparisons with NULL are not true, so unknown
        -- inputs would otherwise fall through to the lowest tier.
        when demand_to_perm_bed_ratio is null or unsheltered_share_pct is null
            then 'UNKNOWN'
        when demand_to_perm_bed_ratio >= {{ var('critical_bed_ratio') }}
            or unsheltered_share_pct >= {{ var('critical_unsheltered_pct') }}
            then 'CRITICAL'
        when demand_to_perm_bed_ratio >= {{ var('high_bed_ratio') }}
            or unsheltered_share_pct >= {{ var('high_unsheltered_pct') }}
            then 'HIGH'
        else 'ELEVATED'
    end as shelter_pressure_tier
from regional
