-- Assumption: I’m using Snowflake syntax. I’m assuming datediff(year, birth_date, fill_date)
-- is acceptable for this exercise, though in production I’d adjust for whether the birthday
-- has occurred yet in the fill year.

/* 
For a rolling 3-month window instead of all previous months, use
'rows between 2 preceding and current row'

For month-over-month change:
monthly_paid_claims
  - lag(monthly_paid_claims) over (
        partition by plan_id
        order by claim_month
    ) as mom_change

For top-N per group, row_number() in a CTE and then 'where rank < x'
*/

with claims_members as (
    select 
        c.claim_id,
        c.member_id,
        c.fill_date,
        m.birth_date,
        datediff(year, m.birth_date, c.fill_date) as age
    from claims c
    left join members m 
        on c.member_id = m.member_id
    where c.status = 'paid'
)

select
    claim_id,
    member_id,
    fill_date,
    birth_date,
    case
        when age <= 17 then '0-17'
        when age <= 34 then '18-34'
        when age <= 64 then '35-64'
        when age >= 65 then '65+'
        else null
    end as age_band
from claims_members;