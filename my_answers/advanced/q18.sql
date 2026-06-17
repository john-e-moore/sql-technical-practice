/* Would be more readable with a second CTE but slower I believe. 

***Mistake: cannot use window functions inside a where clause; need the CTE. Also may not be faster.

*/
with claims_member_months as (
    select
        member_id,
        date_trunc('month', fill_date) as claim_month,
        sum(paid_amount) as monthly_amount_paid
    from claims
    where status = 'paid'
    group by 1,2
)
select
    *,
    lag(monthly_paid_amount, 1) over (
        partition by member_id
        order by claim_month
    ) as prior_month_paid_amount,
    lag(monthly_paid_amount, 2) over (
        partition by member_id
        order by claim_month
    ) as two_months_prior_month_paid_amount
from claims_member_months
where
    monthly_amount_paid > lag(monthly_paid_amount, 1) over (
        partition by member_id
        order by claim_month
    )
    and
    lag(monthly_paid_amount, 1) over (
        partition by member_id
        order by claim_month
    ) > lag(monthly_paid_amount, 2) over (
        partition by member_id
        order by claim_month
    )
order by 2,1;