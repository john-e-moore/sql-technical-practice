with ranked as (
    select
        member_id,
        first_name,
        last_name,
        birth_date,
        gender,
        updated_at,
        row_number() over(partition by member_id order by updated_at desc) as _rank
    from members
)
select 
    member_id,
    first_name,
    last_name,
    birth_date,
    gender,
    updated_at
from ranked
where _rank = 1;