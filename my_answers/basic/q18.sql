with claims_months as (
    select 
        plan_id,
        date_trunc(fill_date, 'month') as claim_month,
    from claims
    where status = 'paid'
),
monthly_claims as (
    select
        plan_id, 
        claim_month,
        count(*) as monthly_paid_claims
    from claims_months
    group by 1,2
)
select
    plan_id,
    claim_month,
    monthly_paid_claims,
    sum(monthly_paid_claims) over (
        partition by plan_id
        order by claim_month
        rows between unbounded preceding and current row
    ) as cumulative_paid_claims
from monthly_claims
order by plan_id, claim_month;
    