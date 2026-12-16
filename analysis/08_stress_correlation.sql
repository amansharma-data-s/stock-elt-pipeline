-- Analysis 6: do sector correlations rise on the worst market days?

-- Step 1: one return per sector per day (same as the correlation query)
with sector_daily as (
    select
        dc.sector,
        fdr.trading_date,
        avg(fdr.log_return) as sector_return
    from `dbt_dev.fact_daily_returns` as fdr
    join `dbt_dev.dim_company` as dc
        on fdr.ticker = dc.ticker
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
    group by dc.sector, fdr.trading_date
),

-- Step 2: one return for the whole market per day (average of all stocks)
market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

-- Step 3: the stress line = the 5th percentile of market returns
stress_line as (
    select approx_quantiles(market_return, 100)[offset(5)] as line
    from market_daily
),

-- Step 4: flag each day: true if the market return is at or below the line
flagged as (
    select
        m.trading_date,
        m.market_return <= s.line as is_stress
    from market_daily as m
    cross join stress_line as s
),

-- Step 5: correlation for every sector pair, on stress days and on calm days
pairs as (
    select
        a.sector as sector_a,
        b.sector as sector_b,
        corr(if(f.is_stress, a.sector_return, null),
             if(f.is_stress, b.sector_return, null)) as corr_stress,
        corr(if(not f.is_stress, a.sector_return, null),
             if(not f.is_stress, b.sector_return, null)) as corr_calm,
        countif(f.is_stress) as n_stress_days
    from sector_daily as a
    join sector_daily as b
        on a.trading_date = b.trading_date
       and a.sector < b.sector
    join flagged as f
        on a.trading_date = f.trading_date
    group by sector_a, sector_b
)

-- Step 6: how much did the correlation change in stress?
select
    *,
    corr_stress - corr_calm as change
from pairs
order by change desc;