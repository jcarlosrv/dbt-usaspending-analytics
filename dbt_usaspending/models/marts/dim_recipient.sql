{{
	config(materialized='table')
}}

with awards as (
	select distinct 
		recipient_name
	from {{ ref('int_awards_enriched') }}
	where recipient_name is not null
),
final as (
	select 
		{{ dbt_utils.generate_surrogate_key(['recipient_name']) }} as recipient_key,
		recipient_name
	from awards
)

select * from final