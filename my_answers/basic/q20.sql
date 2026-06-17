with claims_members as (
    select 
        c.claim_id,
        c.member_id,
        c.fill_date,
        m.birth_date,
        date_part(c.fill_date - m.birth_date, 'year')::int as age
    from claims c
    left join members m on c.member_id = m.member_id
    where status = 'paid'
)
select
    *,
    case
        when age <= 17 then 1
        when age <= 34 then 2
        when age <= 64 then 3
        when age > 65 then 4
        else null
    end as age_band
from claims_members;