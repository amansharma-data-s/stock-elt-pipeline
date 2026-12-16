{{ config(materialized='table') }}

-- Bulk rows only: the ~10-year gap between bulk and live data would make
-- LAG compute a false return across the gap.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from {{ ref('fact_daily_prices') }}
    where source = 'bulk'
),

returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
),

flagged_returns as (
    select
        r.ticker,
        r.trading_date,
        r.close,
        r.prev_close,
        r.log_return,
        s.event_type as corporate_action_type,
        s.event_type is not null as is_suspect_return
    from returns as r
    left join {{ ref('corporate_actions') }} as s
        on r.ticker = s.ticker
       and r.trading_date = s.trading_date
)

select
    ticker,
    trading_date,
    close,
    prev_close,
    log_return,
    is_suspect_return,
    corporate_action_type
from flagged_returns