with ranked as (
    select 
        claim_id,
        member_id,
        pharmacy_id,
        drug_id,
        status,
        status_updated_at,
        row_number() over (partition by claim_id order by status_updated_at desc) as _rank
    from claims
)
select *
from ranked
where _rank = 1;