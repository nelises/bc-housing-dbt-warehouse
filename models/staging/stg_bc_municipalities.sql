with source as (
    select * from {{ ref('raw_bc_municipalities') }}
)

select
    trim(municipality_id) as municipality_id,
    trim(municipality_name) as municipality_name,
    trim(health_authority) as health_authority,
    cast(population_2025 as integer) as population_2025,
    cast(is_fraser_valley as boolean) as is_fraser_valley
from source
