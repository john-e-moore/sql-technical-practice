with paid_claims as (
    select
        claim_id,
        member_id,
        plan_id,
        fill_date
    from claims
    where status = 'paid'
)
select
    c.claim_id,
    c.member_id,
    c.plan_id,
    c.fill_date
from paid_claims c
left join eligibility e
    on c.member_id = e.member_id
    and c.plan_id = e.plan_id
where
    c.fill_date < e.eligibility_start_date
    or c.fill_date > e.eligibility_end_date;