{{ config(materialized='table') }}

-- One row per stock: risk measures (beta, volatility, max drawdown) plus fundamentals ratios.

-- Market return per day (average of all stocks)
with market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from {{ ref('fact_daily_returns') }}
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

-- Beta and annualized volatility per stock
stock_risk as (
    select
        fdr.ticker,
        covar_samp(fdr.log_return, m.market_return)
            / var_samp(m.market_return) as beta,
        stddev(fdr.log_return) * sqrt(252) as annual_vol,
        count(*) as n_days
    from {{ ref('fact_daily_returns') }} as fdr
    join market_daily as m
        on fdr.trading_date = m.trading_date
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by fdr.ticker
    having count(*) >= 250
),

-- Drawdown path (suspect days count as 0)
path as (
    select
        ticker,
        trading_date,
        sum(if(is_suspect_return, 0, log_return))
            over (partition by ticker order by trading_date) as cum_log_return
    from {{ ref('fact_daily_returns') }}
),
peaks as (
    select
        *,
        max(cum_log_return)
            over (partition by ticker order by trading_date) as running_peak
    from path
),
stock_dd as (
    select
        ticker,
        min(exp(cum_log_return - running_peak) - 1) as max_drawdown
    from peaks
    group by ticker
),

-- Fundamentals ratios per company (average of its yearly rows)
stock_fund as (
    select
        ticker,
        avg(safe_divide(long_term_debt, total_equity)) as debt_to_equity,
        avg(safe_divide(net_income, total_revenue))    as net_margin,
        avg(safe_divide(net_income, total_equity))     as roe
    from {{ ref('fact_fundamentals') }}
    where total_equity > 0
    group by ticker
)

select
    dc.ticker,
    dc.company_name,
    dc.sector,
    r.beta,
    r.annual_vol,
    dd.max_drawdown,
    r.n_days,
    f.debt_to_equity,
    f.net_margin,
    f.roe
from stock_risk as r
join {{ ref('dim_company') }} as dc
    on r.ticker = dc.ticker
join stock_dd as dd
    on r.ticker = dd.ticker
left join stock_fund as f      -- left join: keep stocks without usable fundamentals
    on r.ticker = f.ticker