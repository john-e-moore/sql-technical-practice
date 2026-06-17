select
    drug_id,
    date_trunc('month', fill_date) as claim_month,
    count(*) as paid_claim_count,
    sum(paid_amount) as total_paid_amount
from claims
where status = 'paid'
group by 1,2
order by 1,2;