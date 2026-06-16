select * 
from {{ ref('fct_awards') }}
where awarding_agency_name is null