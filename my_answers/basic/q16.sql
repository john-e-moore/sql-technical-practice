with paid_claims_by_month as (
    select
        member_id,
        date_trunc('month', fill_date) as claim_month,
        sum(paid_amount) as monthly_paid_amount
    from claims
    where status = 'paid'
    group by 1,2
)
select 
    *,
    sum(monthly_paid_amount) over (
        partition by member_id
        order by claim_month 
        rows between unbounded preceding and current row
    ) as cumulative_paid_amount
from paid_claims_by_month
order by 2,1;
