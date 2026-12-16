{{ config(materialized='table') }}

-- Correlations between fundamentals ratios and risk, in three scenarios (one row each).
-- Companies without usable fundamentals (null ratios) are left out.

with base as (
    select *
    from {{ ref('agg_stock_risk') }}
    where debt_to_equity is not null
)

select
    'all companies' as scenario,
    count(*) as n_companies,
    corr(debt_to_equity, beta)       as de_vs_beta,
    corr(debt_to_equity, annual_vol) as de_vs_vol,
    corr(net_margin, beta)           as margin_vs_beta,
    corr(net_margin, annual_vol)     as margin_vs_vol,
    corr(roe, beta)                  as roe_vs_beta,
    corr(roe, annual_vol)            as roe_vs_vol
from base

union all

select
    'without Financials',
    count(*),
    corr(debt_to_equity, beta),
    corr(debt_to_equity, annual_vol),
    corr(net_margin, beta),
    corr(net_margin, annual_vol),
    corr(roe, beta),
    corr(roe, annual_vol)
from base
where sector != 'Financials'

union all

select
    'without extreme debt (D/E >= 20)',
    count(*),
    corr(debt_to_equity, beta),
    corr(debt_to_equity, annual_vol),
    corr(net_margin, beta),
    corr(net_margin, annual_vol),
    corr(roe, beta),
    corr(roe, annual_vol)
from base
where debt_to_equity < 20