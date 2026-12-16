-- Analysis 2: Maximum drawdown per stock (worst fall from a previous peak)

-- Step 1: build each stock's growth path.
-- Log returns add up over time, so a running sum = the stock's path.
-- Suspect return days (splits, spin-offs) count as 0, because no real money was lost.
with path as (
    select
        ticker,
        trading_date,
        sum(if(is_suspect_return, 0, log_return))
            over (partition by ticker order by trading_date) as cum_log_return
    from `dbt_dev.fact_daily_returns`
),

-- Step 2: for each day, find the highest point the path has reached so far.
-- A running maximum: "partition by ticker" keeps stocks separate,
-- "order by trading_date" makes it grow day by day.
peaks as (
    select
        *,
        max(cum_log_return)
            over (partition by ticker order by trading_date) as running_peak
    from path
),

-- Step 3: measure how far below the peak the stock is each day.
-- exp(...) - 1 converts log units back to a percentage:
-- 0 = at the peak, -0.5 = 50% below the peak.
drawdowns as (
    select
        ticker,
        trading_date,
        exp(cum_log_return - running_peak) - 1 as drawdown
    from peaks
)

-- Step 4: keep the worst day per stock and add the sector.
-- Drawdowns are negative, so min() gives the deepest drop.
select
    d.ticker,
    c.sector,
    min(d.drawdown) as max_drawdown
from drawdowns as d
join `dbt_dev.dim_company` as c   -- inner join: every ticker here exists in dim_company
    on d.ticker = c.ticker
group by d.ticker, c.sector
order by max_drawdown             -- most negative first = worst stocks on top
limit 20;