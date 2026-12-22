-- Fails if any shelter capacity or homeless count metric is negative.
select
    municipality_id,
    report_year,
    unsheltered_count,
    sheltered_count,
    permanent_shelter_beds,
    winter_extreme_weather_beds
from {{ ref('int_regional_housing_pressure') }}
where unsheltered_count < 0
   or sheltered_count < 0
   or permanent_shelter_beds <= 0
   or winter_extreme_weather_beds < 0
