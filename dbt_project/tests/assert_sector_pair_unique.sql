select
    sector_a,
    sector_b,
    count(*) as n_rows
from {{ ref('agg_sector_correlation') }}
group by sector_a, sector_b
having count(*) > 1