with ranked as (
    select 
        member_id,
        plan_id,
        eligibility_start_date,
        eligibility_end_date,
        updated_at,
        is_active,
        row_number() over (partition by member_id, plan_id order by updated_at desc, eligibility_start_date desc) as _rank
    from eligibility
)
select *
from ranked
where _rank = 1;