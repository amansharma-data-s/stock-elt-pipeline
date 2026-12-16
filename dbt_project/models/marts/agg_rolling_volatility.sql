{{ config(materialized='table') }}

-- One row per sector per day: 60-day rolling volatility of the equal-weighted sector return.

with daily as (
    select
        dc.sector,
        fdr.trading_date,
        avg(fdr.log_return) as sector_return
    from {{ ref('fact_daily_returns') }} as fdr
    join {{ ref('dim_company') }} as dc
        on fdr.ticker = dc.ticker
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by dc.sector, fdr.trading_date
),

rolling as (
    select
        sector,
        trading_date,
        stddev(sector_return)
            over (partition by sector order by trading_date
                  rows between 59 preceding and current row) * sqrt(252) as vol_60d,
        count(*)
            over (partition by sector order by trading_date
                  rows between 59 preceding and current row) as days_in_window
    from daily
)

select
    sector,
    trading_date,
    vol_60d
from rolling
where days_in_window = 60