with monthly_paid as (
    select
        plan_id,
        date_trunc('month', fill_date) as claim_month,
        sum(paid_amount) as monthly_paid_amount
    from claims
    where status = 'paid'
    group by 1, 2
)

select
    plan_id,
    claim_month,
    monthly_paid_amount,
    sum(monthly_paid_amount) over (
        partition by plan_id
        order by claim_month
        rows between 2 preceding and current row
    ) as rolling_3_month_paid_amount
from monthly_paid
order by plan_id, claim_month;