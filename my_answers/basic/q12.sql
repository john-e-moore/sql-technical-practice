select
    p.pharmacy_id,
    p.pharmacy_name
from pharmacies p
left join claims c
    on p.pharmacy_id = c.pharmacy_id
where c.status <> 'paid';