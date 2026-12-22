{% snapshot snap_shelter_capacity %}

{{
    config(
      target_schema='snapshots',
      unique_key='shelter_record_id',
      strategy='timestamp',
      updated_at='updated_at',
    )
}}

select
    shelter_record_id,
    municipality_id,
    report_year,
    permanent_shelter_beds,
    winter_extreme_weather_beds,
    total_seasonal_beds,
    updated_at
from {{ ref('stg_shelter_capacity') }}

{% endsnapshot %}
