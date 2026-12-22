-- Sanity check: sheltered individuals should not exceed total permanent + winter extreme-weather capacity.
select
    municipality_id,
    report_year,
    sheltered_count,
    total_seasonal_beds
from {{ ref('int_regional_housing_pressure') }}
where sheltered_count > total_seasonal_beds
