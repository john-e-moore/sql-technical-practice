with
    drugs_by_plan_and_paid_amount as (
        select
            plan_id,
            drug_id,
            sum(paid_amount) as total_paid_amount
        from claims
        where status = 'paid'
        group by 1,2
    ),
    ranked as (
        select
        *,
        row_number() over (
            partition by plan_id, drug_id
            order by total_paid_amount desc
        ) as drug_rank
    )
select
    r.plan_id,
    d.drug_id,
    d.drug_name,
    r.total_paid_amount,
    r.drug_rank
from ranked r
join drugs_by_paid_amount d
    on r.plan_id = d.plan_id
    and r.drug_id = d.drug_id
where r.drug_rank <= 3
order by 1,2;