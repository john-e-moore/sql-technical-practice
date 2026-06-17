with pharmacy_month_counts as (
    select
        pharmacy_id,
        sum(
            case
                when date_trunc('month', fill_date) = '2026-05-01'::date
                 and status = 'paid'
                then 1
                else 0
            end
        ) as prior_month_paid_claims,
        sum(
            case
                when date_trunc('month', fill_date) = '2026-06-01'::date
                 and status = 'paid'
                then 1
                else 0
            end
        ) as current_month_paid_claims
    from claims
    where fill_date >= '2026-05-01'::date
      and fill_date < '2026-07-01'::date
    group by pharmacy_id
)

select
    pharmacy_id,
    prior_month_paid_claims,
    current_month_paid_claims
from pharmacy_month_counts
where prior_month_paid_claims > 0
  and current_month_paid_claims = 0;