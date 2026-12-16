{{ config(materialized='table') }}

-- One row per sector pair: correlation over all days, on the 5% worst market days, and on the other days.

with sector_daily as (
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

market_daily as (
    select
        trading_date,
        avg(log_return) as market_return
    from {{ ref('fact_daily_returns') }}
    where is_suspect_return = false
      and log_return is not null
    group by trading_date
),

stress_line as (
    select approx_quantiles(market_return, 100)[offset(5)] as line
    from market_daily
),

flagged as (
    select
        m.trading_date,
        m.market_return <= s.line as is_stress
    from market_daily as m
    cross join stress_line as s
)

select
    a.sector as sector_a,
    b.sector as sector_b,
    corr(a.sector_return, b.sector_return) as corr_all,
    corr(if(f.is_stress, a.sector_return, null),
         if(f.is_stress, b.sector_return, null)) as corr_stress,
    corr(if(not f.is_stress, a.sector_return, null),
         if(not f.is_stress, b.sector_return, null)) as corr_calm,
    corr(if(f.is_stress, a.sector_return, null),
         if(f.is_stress, b.sector_return, null))
      - corr(if(not f.is_stress, a.sector_return, null),
             if(not f.is_stress, b.sector_return, null)) as change,
    countif(f.is_stress) as n_stress_days
from sector_daily as a
join sector_daily as b
    on a.trading_date = b.trading_date
   and a.sector < b.sector
join flagged as f
    on a.trading_date = f.trading_date
group by sector_a, sector_b