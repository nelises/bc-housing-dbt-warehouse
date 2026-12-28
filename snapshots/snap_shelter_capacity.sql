{% snapshot snap_shelter_capacity %}

{#
  strategy='check' compares the bed columns themselves. The previous
  strategy='timestamp' only looked at updated_at, so a corrected bed count was
  missed whenever the publisher forgot to bump that column, which is common in
  hand-maintained CSV releases.
#}
{{
    config(
      target_schema=var('snapshot_schema'),
      unique_key='shelter_record_id',
      strategy='check',
      check_cols=['permanent_shelter_beds', 'winter_extreme_weather_beds'],
      hard_deletes='invalidate',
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
