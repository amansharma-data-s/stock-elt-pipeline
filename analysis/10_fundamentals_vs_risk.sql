-- Analysis 8: do fundamentals go together with risk? (one row per company)

-- Step 1: one market return per day
with market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

-- Step 2: risk per stock: beta and annualized volatility
stock_risk as (
    select
        fdr.ticker,
        covar_samp(fdr.log_return, m.market_return)
            / var_samp(m.market_return) as beta,
        stddev(fdr.log_return) * sqrt(252) as annual_vol,
        count(*) as n_days
    from `dbt_dev.fact_daily_returns` as fdr
    join market_daily as m
        on fdr.trading_date = m.trading_date
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by fdr.ticker
    having count(*) >= 250
),

-- Step 3: ratios per company = average over its yearly rows
-- (total_equity > 0 protects against ratios that mean nothing)
stock_fund as (
    select
        ticker,
        avg(safe_divide(long_term_debt, total_equity)) as debt_to_equity,
        avg(safe_divide(net_income, total_revenue))    as net_margin,
        avg(safe_divide(net_income, total_equity))     as roe,
        count(*) as n_years
    from `dbt_dev.fact_fundamentals`
    where total_equity > 0
    group by ticker
)

-- Step 4: how strongly does each ratio go with each risk measure?
select
    count(*) as n_companies,
    corr(f.debt_to_equity, r.beta)       as de_vs_beta,
    corr(f.debt_to_equity, r.annual_vol) as de_vs_vol,
    corr(f.net_margin, r.beta)           as margin_vs_beta,
    corr(f.net_margin, r.annual_vol)     as margin_vs_vol,
    corr(f.roe, r.beta)                  as roe_vs_beta,
    corr(f.roe, r.annual_vol)            as roe_vs_vol
from stock_risk as r
join stock_fund as f
    on r.ticker = f.ticker;

-- without financials 
-- Analysis 8: do fundamentals go together with risk? (one row per company)

-- Step 1: one market return per day
with market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

-- Step 2: risk per stock: beta and annualized volatility
stock_risk as (
    select
        fdr.ticker,
        covar_samp(fdr.log_return, m.market_return)
            / var_samp(m.market_return) as beta,
        stddev(fdr.log_return) * sqrt(252) as annual_vol,
        count(*) as n_days
    from `dbt_dev.fact_daily_returns` as fdr
    join market_daily as m
        on fdr.trading_date = m.trading_date
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by fdr.ticker
    having count(*) >= 250
),

-- Step 3: ratios per company = average over its yearly rows
-- (total_equity > 0 protects against ratios that mean nothing)
stock_fund as (
    select
        ticker,
        avg(safe_divide(long_term_debt, total_equity)) as debt_to_equity,
        avg(safe_divide(net_income, total_revenue))    as net_margin,
        avg(safe_divide(net_income, total_equity))     as roe,
        count(*) as n_years
    from `dbt_dev.fact_fundamentals`
    where total_equity > 0
    group by ticker
)

-- Step 4: how strongly does each ratio go with each risk measure?
select
    count(*) as n_companies,
    corr(f.debt_to_equity, r.beta)       as de_vs_beta,
    corr(f.debt_to_equity, r.annual_vol) as de_vs_vol,
    corr(f.net_margin, r.beta)           as margin_vs_beta,
    corr(f.net_margin, r.annual_vol)     as margin_vs_vol,
    corr(f.roe, r.beta)                  as roe_vs_beta,
    corr(f.roe, r.annual_vol)            as roe_vs_vol
from stock_risk as r
join stock_fund as f
    on r.ticker = f.ticker
join `dbt_dev.dim_company` as dc 
on r.ticker = dc.ticker
where dc.sector != 'Financials';

-- Outlier check: most extreme debt-to-equity values per company
with stock_fund as (
    select
        ticker,
        avg(safe_divide(long_term_debt, total_equity)) as debt_to_equity,
        min(total_equity) as min_equity,
        count(*) as n_years
    from `dbt_dev.fact_fundamentals`
    where total_equity > 0
    group by ticker
)
select
    f.ticker,
    dc.sector,
    f.debt_to_equity,
    f.min_equity,
    f.n_years
from stock_fund as f
join `dbt_dev.dim_company` as dc
    on f.ticker = dc.ticker
order by f.debt_to_equity desc
limit 10;
-- Analysis 8b: robustness check, debt-to-equity correlations without extreme ratios (>= 20)

with market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

stock_risk as (
    select
        fdr.ticker,
        covar_samp(fdr.log_return, m.market_return)
            / var_samp(m.market_return) as beta,
        stddev(fdr.log_return) * sqrt(252) as annual_vol
    from `dbt_dev.fact_daily_returns` as fdr
    join market_daily as m
        on fdr.trading_date = m.trading_date
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by fdr.ticker
    having count(*) >= 250
),

stock_fund as (
    select
        ticker,
        avg(safe_divide(long_term_debt, total_equity)) as debt_to_equity
    from `dbt_dev.fact_fundamentals`
    where total_equity > 0
    group by ticker
)

select
    count(*) as n_companies,
    corr(f.debt_to_equity, r.beta)       as de_vs_beta,
    corr(f.debt_to_equity, r.annual_vol) as de_vs_vol
from stock_risk as r
join stock_fund as f
    on r.ticker = f.ticker
where f.debt_to_equity < 20;