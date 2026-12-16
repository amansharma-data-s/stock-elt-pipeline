{{ config(materialized='table') }}

-- One row per sector: the scorecard for the dashboard.

-- Part 1: per-stock measures averaged by sector (from agg_stock_risk)
with stock_summary as (
    select
        sector,
        count(*) as n_stocks,
        avg(beta) as avg_beta,
        min(beta) as min_beta,
        max(beta) as max_beta,
        avg(annual_vol) as avg_stock_vol,
        avg(max_drawdown) as avg_max_drawdown
    from {{ ref('agg_stock_risk') }}
    group by sector
),

-- Part 2: VaR and CVaR from the daily returns
returns as (
    select
        dc.sector,
        fdr.log_return
    from {{ ref('fact_daily_returns') }} as fdr
    join {{ ref('dim_company') }} as dc
        on fdr.ticker = dc.ticker
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
),
var_by_sector as (
    select
        sector,
        approx_quantiles(log_return, 100)[offset(5)] as var_5
    from returns
    group by sector
),
tail_risk as (
    select
        r.sector,
        v.var_5,
        avg(r.log_return) as cvar_5
    from returns as r
    join var_by_sector as v
        on r.sector = v.sector
    where r.log_return <= v.var_5
    group by r.sector, v.var_5
)

select
    s.sector,
    s.n_stocks,
    s.avg_beta,
    s.min_beta,
    s.max_beta,
    s.avg_stock_vol,
    s.avg_max_drawdown,
    t.var_5,
    t.cvar_5
from stock_summary as s
join tail_risk as t
    on s.sector = t.sector