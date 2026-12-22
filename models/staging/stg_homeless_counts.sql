with source as (
    select * from {{ ref('raw_bc_homeless_counts') }}
),

deduplicated as (
    select
        trim(count_id) as count_id,
        trim(municipality_id) as municipality_id,
        cast(report_year as integer) as report_year,
        cast(period_start as date) as period_start,
        cast(period_end as date) as period_end,
        cast(unsheltered_count as integer) as unsheltered_count,
        cast(sheltered_count as integer) as sheltered_count,
        cast(unsheltered_count as integer) + cast(sheltered_count as integer) as total_unhoused_count,
        trim(source_note) as source_note,
        row_number() over (
            partition by trim(municipality_id), cast(report_year as integer)
            order by cast(period_end as date) desc, trim(count_id) desc
        ) as row_num
    from source
)

select
    count_id,
    municipality_id,
    report_year,
    period_start,
    period_end,
    unsheltered_count,
    sheltered_count,
    total_unhoused_count,
    source_note
from deduplicated
where row_num = 1
