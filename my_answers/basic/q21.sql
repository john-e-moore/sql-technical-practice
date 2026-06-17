select
    c.claim_id,
    c.pharmacy_id,
    p.pharmacy_type,
    case
        when p.pharmacy_type = 'mail_order' then 1
        else 0
    end as mail_order_flag
from claims c
left join pharmacies p
    on c.pharmacy_id = p.pharmacy_id
where c.status = 'paid';