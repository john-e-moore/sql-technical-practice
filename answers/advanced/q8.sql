select
    c.claim_id,
    c.member_id,
    c.plan_id,
    c.fill_date
from claims c
where c.status = 'paid'
  and exists ( -- a record in the eligibility table with same member_id and plan_id
      select 1
      from eligibility e
      where e.member_id = c.member_id
        and e.plan_id = c.plan_id
  )
  and not exists ( -- valid claim with same member_id and plan_id
      select 1
      from eligibility e
      where e.member_id = c.member_id
        and e.plan_id = c.plan_id
        and c.fill_date between e.eligibility_start_date and e.eligibility_end_date
  );

/*
exists asks:

“Does at least one matching row exist in this other table?”

It returns true or false.
*/