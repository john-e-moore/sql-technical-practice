/* Enrich claims with attributes from members and plans dimensions.

***Important note: if members or plans can contain multiple rows per key, we would want to deduplicate those dimensions before joining

*/

select 
    c.claim_id,
    c.member_id,
    m.birth_date as member_birth_date,
    c.plan_id,
    p.plan_name,
    p.line_of_business,
    c.paid_amount
from claims c
left join members m on c.member_id = m.member_id
left join plans p on c.plan_id = p.plan_id
where c.status = 'paid';