select
    sector,
    trading_date,
    count(*) as n_rows
from {{ ref('agg_rolling_volatility') }}
group by sector, trading_date
having count(*) > 1