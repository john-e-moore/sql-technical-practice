with eligibility_ranked as (
    select
        member_id,
        plan_id,
        eligibility_start_date,
        eligibility_end_date,
        updated_at,
        is_active,
        row_number() over (
            partition by member_id, plan_id
            order by updated_at desc
        ) as recency_rank
    from eligibility
),

eligibility_latest as (
    select
        member_id,
        plan_id,
        eligibility_start_date,
        eligibility_end_date,
        is_active
    from eligibility_ranked
    where recency_rank = 1
)

select
    c.claim_id,
    c.member_id,
    c.plan_id,
    c.fill_date,
    e.eligibility_start_date,
    e.eligibility_end_date,
    e.is_active
from claims c
join eligibility_latest e
    on c.member_id = e.member_id
    and c.plan_id = e.plan_id
where c.status = 'paid'
  and e.is_active = false
order by c.member_id, c.plan_id, c.fill_date;