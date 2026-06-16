{{
	config(
		materialized='incremental',
		unique_key='award_id'
	)
}}

with enriched as (
	select * from {{ ref('int_awards_enriched') }}
),

agencies as (
	select * from {{ ref('dim_agency') }}
),

recipients as (
	select * from {{ ref('dim_recipient') }}
),

final as (
	select 
        enriched.award_id,
        enriched.award_number,
        enriched.start_date,
        enriched.end_date,
        enriched.award_amount_usd,
        enriched.award_category,
        enriched.fiscal_year,
        enriched.awarding_agency_name,
        enriched.awarding_sub_agency_name,
        enriched.recipient_name,
        agencies.agency_key,
        recipients.recipient_key
    from enriched
    left join agencies on enriched.awarding_agency_name = agencies.agency_name
    left join recipients using (recipient_name)
)

select * from final

{% if is_incremental() %}
    where start_date > (Select max(start_date) from {{this}})
{% endif %}