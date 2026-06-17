/*
For ties, I would use dense_rank() if we needed exactly 3, or rank() if ties are okay.
*/

with 
    claims_count as (
        select
            plan_id,
            pharmacy_id,
            count(*) as total_claims
        from claims
        group by 1,2
    ),
    rejected_claims_count as (
        select
            plan_id,
            pharmacy_id,
            count(*) as rejected_claims
        from claims
        where status = 'rejected'
        group by 1,2
    ),
    rejected_rates as (
        select
            c.plan_id,
            c.pharmacy_id,
            c.total_claims,
            r.rejected_claims,
            r.rejected_claims::decimal/c.total_claims::decimal as rejected_rate
        from
            claims_count c
            left join rejected_claims_count r
                on c.plan_id = r.plan_id
                and c.pharmacy_id = r.pharmacy_id
    ),
    ranked as (
        select
            *,
            rank() over (order by rejected_rate desc) as pharmacy_rank
        from rejected_rates
    )
select *
from ranked
order by pharmacy_rank
limit 3;
