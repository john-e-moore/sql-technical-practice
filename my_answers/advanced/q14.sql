with paid_claims_with_month as (
    select
        c.plan_id,
        m.claim_month
    from month_spine m
    left join claims c -- left join to keep all months
        on m.claim_month = date_trunc('month', c.fill_date)
    where c.status = 'paid'
)
select
    plan_id,
    claim_month,
    coalesce(count(*), 0) as paid_claim_count -- replace null with 0 for empty month
from paid_claims_with_month
group by 1,2
order by 2,1;