select
    c.claim_id,
    d.drug_id,
    d.drug_name,
    d.generic_indicator,
    c.paid_amount
from claims c
left join drugs d 
    on c.drug_id = d.drug_id
where c.status = 'paid';