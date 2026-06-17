/* 
Find members who have at least one paid claim but do not have any active eligibility record as of the claim fill date.

Could use CTE but probably a good candidate for exists.
*/

select
    distinct c.member_id
from claims c
where
    c.status = 'paid'
    and not exists (
        select 1
        from eligibility e
        where
            c.member_id = e.member_id
            and c.plan_id = e.plan_id
            and c.fill_date between e.eligibility_start_date and e.eligibility_end_date
            and e.is_active = true
    )
;