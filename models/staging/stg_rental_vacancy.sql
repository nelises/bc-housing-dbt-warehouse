with source as (
    select * from {{ ref('raw_cmhc_rental_vacancy') }}
)

select
    trim(rental_id) as rental_id,
    trim(municipality_id) as municipality_id,
    cast(report_year as integer) as report_year,
    cast(vacancy_rate_pct as numeric(5, 2)) as vacancy_rate_pct,
    cast(avg_1br_rent_cad as integer) as avg_1br_rent_cad
from source
