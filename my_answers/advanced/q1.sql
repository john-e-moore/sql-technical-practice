with 
    eligibility_ranked as (
        select
            member_id,
            plan_id,
            row_number() over (
                partition by member_id, plan_id
                order by updated_at desc
            ) as recency_rank
        from eligibility
    ),
    eligibility_latest as (
        select
            member_id,
            plan_id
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
left join eligibility e -- claim grain; ensure paid & eligible
    on c.member_id = e.member_id
    and c.plan_id = e.plan_id
    and c.fill_date between e.eligibility_start_date and e.eligibility_end_date
    and c.status = 'paid'
join eligibility_latest l -- inner join to ensure latest member-plan is selected
    on c.member_id = l.member_id
    and c.plan_id = l.plan_id
    and l.is_active = false
order by 2,3;
