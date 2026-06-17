with members_ranked_by_updated_at as (
    select
        member_id,
        birth_date,
        row_number() over (
            partition by member_id
            order by updated_at desc
        ) as rank_by_most_recently_updated
    from members
),
paid_claims_aggregated as (
    select
        member_id,
        count(*) as paid_claim_count,
        sum(paid_amount) as total_paid_amount
    from claims
    where status = 'paid' 
    group by 1
)
select
    case
        when datediff(m.birth_date, c.fill_date, 'year') between 0 and 17 then '0-17'
        when datediff(m.birth_date, c.fill_date, 'year') between 18 and 34 then '18-34'
        when datediff(m.birth_date, c.fill_date, 'year') between 35 and 64 then '35-64'
        when datediff(m.birth_date, c.fill_date, 'year') >= 65 then '65+'
        else 'unknown'
    end as age_band,
    p.paid_claim_count,
    p.total_paid_amount
from paid_claims_aggregated p
left join claims c -- left joining to maintain paid claim grain but also get fill date
    on p.member_id = c.member_id
left join members m 
    on p.member_id = m.member_id
    and m.rank_by_most_recently_updated = 1
;