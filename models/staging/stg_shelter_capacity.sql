with source as (
    select * from {{ ref('raw_shelter_capacity') }}
)

select
    trim(shelter_record_id) as shelter_record_id,
    trim(municipality_id) as municipality_id,
    cast(report_year as integer) as report_year,
    cast(permanent_shelter_beds as integer) as permanent_shelter_beds,
    cast(winter_extreme_weather_beds as integer) as winter_extreme_weather_beds,
    cast(permanent_shelter_beds as integer)
        + cast(winter_extreme_weather_beds as integer) as total_seasonal_beds,
    cast(updated_at as timestamp) as updated_at
from source
