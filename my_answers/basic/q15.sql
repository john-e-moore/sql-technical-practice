with monthly_paid_claims as (
    select
        pharmacy_id,
        date_trunc('month', fill_date) as claim_month,
        count(*) as monthly_paid_claims
    from claims
    where status = 'paid'
    group by 1,2
)
select
    *,
    sum(monthly_paid_claims) over (
        partition by pharmacy_id
        order by claim_month
        rows between unbounded preceding and current row
    ) as cumulative_paid_claims
from monthly_paid_claims
order by 2,1;