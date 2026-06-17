with paid_claims_enriched as (
    select
        c.claim_id,
        c.member_id,
        c.plan_id,
        c.fill_date,
        case
            when c.fill_date between e.eligibility_start_date and e.eligibility_end_date then 1
            else 0
        end as is_claim_eligible
    from claims c
    left join eligibility e
        on c.member_id = e.member_id
        and c.plan_id = e.plan_id -- ensures the eligibility record is for the same plan as the claim
    where 
        c.status = 'paid'
),
never_eligible_claims as ( -- I need to also ensure that each of these claim_ids is not present in a different row where is_claim_eligible = 1
    select claim_id
    from paid_claims_enriched
    group by 1
    having sum(is_claim_eligible) < 1
)
select
    p.claim_id,
    p.member_id,
    p.plan_id,
    p.fill_date
from paid_claims_enriched p
join never_eligible_claims n -- inner join eliminates claims that were valid in a different eligibilty window
    on p.claim_id = n.claim_id
where p.is_claim_eligible = 0;

