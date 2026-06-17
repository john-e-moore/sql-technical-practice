select
    p.plan_id,
    m.claim_month,
    count(c.claim_id) as paid_claim_count
from plans p
cross join month_spine m
left join claims c
    on p.plan_id = c.plan_id
    and date_trunc('month', c.fill_date) = m.claim_month
    and c.status = 'paid'
group by 1, 2
order by p.plan_id, m.claim_month;