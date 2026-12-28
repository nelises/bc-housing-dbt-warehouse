-- WARN, not ERROR. PIT "sheltered" totals can legitimately include people in
-- hospitals, detox, or transition houses, who do not occupy a counted shelter
-- bed. An excess deserves a look; it does not prove the data is wrong.
{{ config(severity='warn') }}

select
    municipality_id,
    report_year,
    sheltered_count,
    total_seasonal_beds
from {{ ref('int_regional_housing_pressure') }}
where sheltered_count > total_seasonal_beds
