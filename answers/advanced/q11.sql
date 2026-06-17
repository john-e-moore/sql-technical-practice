select
    p.pharmacy_type,
    count(*) as total_claims,
    sum(case when c.status = 'paid' then 1 else 0 end) as paid_claims,
    sum(case when c.status = 'paid' then 1 else 0 end)::decimal
        / nullif(count(*), 0)::decimal as paid_claim_rate
from claims c
join pharmacies p
    on c.pharmacy_id = p.pharmacy_id
group by 1
order by total_claims desc;