-- Analysis 7: beta of each stock against the equal-weighted market, summarized by sector

-- Step 1: one market return per day (average of all stocks)
with market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

-- Step 2: beta per stock = how it moves with the market / how much the market moves
stock_beta as (
    select
        fdr.ticker,
        covar_samp(fdr.log_return, m.market_return)
            / var_samp(m.market_return) as beta,
        count(*) as n_days
    from `dbt_dev.fact_daily_returns` as fdr
    join market_daily as m
        on fdr.trading_date = m.trading_date      -- same day
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by fdr.ticker
    having count(*) >= 250                        -- skip stocks with under about a year of data
)

-- Step 3: the typical stock per sector
select
    dc.sector,
    avg(sb.beta) as avg_beta,
    min(sb.beta) as min_beta,
    max(sb.beta) as max_beta,
    count(*) as n_stocks
from stock_beta as sb
join `dbt_dev.dim_company` as dc
    on sb.ticker = dc.ticker
group by dc.sector
order by avg_beta desc;