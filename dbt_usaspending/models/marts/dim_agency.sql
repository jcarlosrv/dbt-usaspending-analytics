{{
	config(materialized='table')
}}

with awards as (
	select distinct
		awarding_agency_name,
	from {{ ref('int_awards_enriched') }}
	where awarding_agency_name is not null
),

final as (
	select
		{{ dbt_utils.generate_surrogate_key(['awarding_agency_name']) }}	as agency_key,
		awarding_agency_name												as agency_name,
	from awards
)

select * from final