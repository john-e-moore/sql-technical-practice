select
    pharmacy_id,
    date_trunc('month', fill_date) as claim_month,
    count(*) as paid_claim_count
from claims
where status = 'paid'
group by 1,2;