with paid_claims_agg as (
    select
        plan_id,
        date_trunc('month', fill_date) as claim_month,
        sum(paid_amount) as monthly_paid_amount
    from claims
    where status = 'paid'
    group by 1,2
),
select
    plan_id,
    claim_month,
    monthly_paid_amount,
    lag(monthly_paid_amount, 1) as prior_month_paid_amount,
    coalesce((monthly_paid_amount - lag(monthly_paid_amount, 1)) / lag(monthly_paid_amount, 1), 0) as mom_pct_change
from paid_claims_agg
order by 2,1;