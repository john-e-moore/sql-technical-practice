with paid_claims as (
    select 
        c.claim_id,
        c.drug_id,
        c.paid_amount,
        d.drug_name,
        d.therapeutic_class
    from claims c
    left join drugs d on c.drug_id = d.drug_id
    where status = 'paid'
),
total_paid_by_drug as (
    select
        drug_id,
        drug_name,
        therapeutic_class,
        sum(paid_amount) as total_paid_amount
    from paid_claims
    group by 1,2,3
),
ranked as (
    select
        drug_id,
        drug_name,
        therapeutic_class,
        total_paid_amount,
        row_number() over (partition by drug_id, drug_name, therapeutic_class order by total_paid_amount desc) as drug_rank
    from total_paid_by_class
)
select
    p.therapeutic_class,
    p.drug_id,
    p.drug_name,
    r.total_paid_amount,
    r.drug_rank
from paid_claims p
join ranked r 
    on p.drug_id = r.drug_id
    and p.drug_name = r.drug_name
    and p.therapeutic_class = r.therapeutic_class
where drug_rank <= 5;