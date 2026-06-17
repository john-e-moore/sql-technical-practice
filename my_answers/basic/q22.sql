select
    c.claim_id,
    c.drug_id,
    d.drug_name,
    case
        when d.is_specialty = true then 1
        else 0
    end as specialty_flag
from claims c
left join drugs d
    on c.drug_id = d.drug_id
where c.status = 'paid';