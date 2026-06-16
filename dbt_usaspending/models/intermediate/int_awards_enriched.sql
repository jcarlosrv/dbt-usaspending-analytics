with awards as (
	select * from {{ ref('stg_awards') }}
),

enriched as (
	select
		*,
        {{ fiscal_year('start_date') }} as fiscal_year
    from awards
)
select * from enriched