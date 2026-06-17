with latest_members as (
    select
        member_id,
        birth_date
    from members
    qualify row_number() over (
        partition by member_id
        order by updated_at desc
    ) = 1
),

paid_claims_with_age_band as (
    select
        c.claim_id,
        c.member_id,
        c.fill_date,
        c.paid_amount,
        case
            when datediff(year, m.birth_date, c.fill_date) between 0 and 17 then '0-17'
            when datediff(year, m.birth_date, c.fill_date) between 18 and 34 then '18-34'
            when datediff(year, m.birth_date, c.fill_date) between 35 and 64 then '35-64'
            when datediff(year, m.birth_date, c.fill_date) >= 65 then '65+'
            else 'unknown'
        end as age_band
    from claims c
    left join latest_members m
        on c.member_id = m.member_id
    where c.status = 'paid'
)

select
    age_band,
    count(*) as paid_claim_count,
    sum(paid_amount) as total_paid_amount
from paid_claims_with_age_band
group by 1
order by age_band;