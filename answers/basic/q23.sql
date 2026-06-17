/*
row_number() gives exactly 3 rows per plan, arbitrarily breaking ties unless you add a deterministic tiebreaker.
rank() allows ties, but can skip ranks: 1, 1, 3.
dense_rank() allows ties without gaps: 1, 1, 2.
*/

with claims_count as (
    select
        plan_id,
        pharmacy_id,
        count(*) as total_claims
    from claims
    group by 1, 2
),

rejected_claims_count as (
    select
        plan_id,
        pharmacy_id,
        count(*) as rejected_claims
    from claims
    where status = 'rejected'
    group by 1, 2
),

rejected_rates as (
    select
        c.plan_id,
        c.pharmacy_id,
        c.total_claims,
        coalesce(r.rejected_claims, 0) as rejected_claims,
        coalesce(r.rejected_claims, 0)::decimal
            / nullif(c.total_claims, 0)::decimal as rejected_rate
    from claims_count c
    left join rejected_claims_count r
        on c.plan_id = r.plan_id
        and c.pharmacy_id = r.pharmacy_id
),

ranked as (
    select
        *,
        rank() over (
            partition by plan_id
            order by rejected_rate desc
        ) as pharmacy_rank
    from rejected_rates
)

select
    plan_id,
    pharmacy_id,
    total_claims,
    rejected_claims,
    rejected_rate,
    pharmacy_rank
from ranked
where pharmacy_rank <= 3
order by plan_id, pharmacy_rank, pharmacy_id;