with dup_counts as (
    select
        pharmacy_id,
        claim_id,
        count(*) as duplicate_count
    from claims
    group by 1,2
)
select *
from dup_counts
where duplicate_count > 1;