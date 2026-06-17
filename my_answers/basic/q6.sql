with monthly_paid_claims as (
    select
        plan_id,
        date_trunc('month', fill_date) as claim_month
    from claims
    where status = 'paid'
)
select
    plan_id,
    claim_month,
    sum(paid_amount) as total_paid_amount
from claims
group by 1,2;