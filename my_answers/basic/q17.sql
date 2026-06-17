select
    claim_id,
    plan_id,
    fill_date,
    date_trunc('month', fill_date) as claim_month,
    sum(paid_amount) over rows between 2 preceding and current row (partition by date_trunc('month', fill_date) order by fill_date) as rolling_3_month_paid_amount
from claims
where status = 'paid'