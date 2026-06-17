select
    claim_id,
    member_id,
    paid_amount,
    case
        when paid_amount >= 1000 then 1 else 0
    end as high_cost_flag
from claims
where status = 'paid';