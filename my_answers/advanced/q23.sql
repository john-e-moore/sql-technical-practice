with paid_claims_ranked_by_date as (
    select
        claim_id,
        member_id,
        plan_id,
        drug_id,
        fill_date,
        row_number() over (
            partition by member_id
            order by fill_date desc, paid_amount desc, claim_id
        ) as recent_claim_rank,
        paid_amount
    from claims
    where status = 'paid'
),
most_recent_claims as (
    select
        claim_id,
        member_id,
        plan_id,
        drug_id,
        fill_date,
        paid_amount
    from paid_claims_ranked_by_date
    where recent_claim_rank = 1
)
select
    c.member_id,
    c.claim_id,
    c.fill_date,
    p.plan_name,
    d.drug_name,
    d.therapeutic_class,
    c.paid_amount
from most_recent_claims c
left join plans p
    on c.plan_id = p.plan_id
left join drugs d
    on c.drug_id = d.drug_id
order by 3 desc, 1;