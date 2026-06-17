select
    c.claim_id,
    c.pharmacy_id,
    p.pharmacy_name,
    p.pharmacy_type,
    c.drug_id,
    d.drug_name,
    d.therapeutic_class,
    c.paid_amount
from claims c
    left join pharmacies p on c.pharmacy_id = p.pharmacy_id
    left join drugs d on c.drug_id = d.drug_id
where status = 'paid';