with total_claims_by_pharmacy as (
    select
        p.pharmacy_type,
        count(*) as total_claims
    from claims c
    join pharmacies p on c.pharmacy_id = p.pharmacy_id
    group by 1
),
paid_claims_by_pharmacy as (
    select
        p.pharmacy_type,
        count(*) as paid_claims
    from claims c
    join pharmacies p on c.pharmacy_id = p.pharmacy_id
    where status = 'paid'
    group by 1
)
select
    t.pharmacy_type,
    t.total_claims,
    p.paid_claims,
    coalesce(p.paid_claims::decimal / t.total_claims::decimal, 0) as paid_claim_rate
from total_claims_by_pharmacy t
left join paid_claims_by_pharmacy p
    on t.pharmacy_type = p.pharmacy_type
order by 2 desc;