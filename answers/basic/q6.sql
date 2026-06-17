select
    plan_id,
    date_trunc('month', fill_date) as claim_month,
    sum(paid_amount) as total_paid_amount
from claims
where status = 'paid'
group by 1, 2
order by plan_id, claim_month;