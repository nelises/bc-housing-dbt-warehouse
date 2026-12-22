with regional as (
    select * from {{ ref('int_regional_housing_pressure') }}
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
    unhoused_per_10k_pop,
    permanent_shelter_beds,
    winter_extreme_weather_beds,
    permanent_bed_deficit,
    demand_to_perm_bed_ratio,
    vacancy_rate_pct,
    avg_1br_rent_cad,
    rent_pct_change_vs_prior,
    case
        when demand_to_perm_bed_ratio >= 1.75 or unsheltered_share_pct >= 50.0 then 'CRITICAL'
        when demand_to_perm_bed_ratio >= 1.40 or unsheltered_share_pct >= 40.0 then 'HIGH'
        else 'ELEVATED'
    end as shelter_pressure_tier
from regional
where is_fraser_valley = true
order by report_year desc, demand_to_perm_bed_ratio desc
