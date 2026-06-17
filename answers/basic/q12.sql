select
    p.pharmacy_id,
    p.pharmacy_name
from pharmacies p
left join claims c
    on p.pharmacy_id = c.pharmacy_id
    and c.status = 'paid'
where c.claim_id is null;

-- or slightly clearer with cte

with paid_claims as (
    select
        claim_id,
        pharmacy_id
    from claims
    where status = 'paid'
)

select
    p.pharmacy_id,
    p.pharmacy_name
from pharmacies p
left join paid_claims c
    on p.pharmacy_id = c.pharmacy_id
where c.claim_id is null;