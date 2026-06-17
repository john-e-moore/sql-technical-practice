/*
I'm assuming pharmacies exist with claims in each month and we are not joining to a date spine here.
I think count(*) resolves to 0 instead of null? If not I would be using coalesce.
*/
with
    monthly_paid_claims as (
        select
            pharmacy_id,
            date_trunc('month', fill_date) as fill_month,
            count(*) as paid_claims
        from claims
        where status = 'paid'
        group by 1,2
    ),
    monthly_paid_claims_with_lag as (
        select 
            pharmacy_id,
            lag(paid_claims, 1) over (
                partition by pharmacy_id
                order by fill_month
            ) as prior_month_paid_claims
            paid_claims as current_month_paid_claims,
        from monthly_paid_claims
        where fill_month = date(2026, 6) -- filter as early as possible; not sure if my syntax is correct here.
    )
select *
from monthly_paid_claims_with_lag
where
    prior_month_paid_claims > 0
    and current_month_paid_claims = 0
;

