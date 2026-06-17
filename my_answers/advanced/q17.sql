with claims_ranked_by_date as (
    select
        claim_id,
        member_id,
        plan_id,
        drug_id,
        fill_date,
        row_number() over (
            partition by member_id, plan_id 
            order by fill_date, claim_id
        ) as claim_date_rank
    from claims
    where status = 'paid'
)
select
    member_id,
    plan_id,
    fill_date as first_paid_fill_date,
    claim_id as first_claim_id,
    drug_id
from claims_ranked_by_date
where claim_date_rank = 1
order by 3,4;