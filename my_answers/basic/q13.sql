select
    member_id,
    count(*) as duplicate_count
from members
group by 1
having count(*) > 1;