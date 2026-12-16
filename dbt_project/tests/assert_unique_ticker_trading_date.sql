select
    ticker,
    trading_date,
    count(*) as row_count
from {{ ref('fact_daily_prices') }}
group by ticker, trading_date
having count(*) > 1
