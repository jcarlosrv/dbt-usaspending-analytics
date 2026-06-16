with source as (
	select * from {{ source('usaspending','raw_awards') }}
),

renamed as (
	select
        award_id,
        award_number,
        recipient_name,
        start_date::date                as start_date,
        end_date::date                  as end_date,
        award_amount::decimal(18, 2)    as award_amount_usd,
        'CONTRACTS':: varchar           as award_category,
        awarding_agency_name,
        awarding_sub_agency_name
    from source
)
select * from renamed