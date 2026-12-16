{{ config(materialized='table') }}

select
    dc.sector,
    extract(year from fdr.trading_date) as year,
    stddev(fdr.log_return) * sqrt(252) as annual_vol,
    count(*) as n_returns
from {{ ref('fact_daily_returns') }} as fdr
join {{ ref('dim_company') }} as dc
    on fdr.ticker = dc.ticker
where fdr.is_suspect_return = false
group by dc.sector, year