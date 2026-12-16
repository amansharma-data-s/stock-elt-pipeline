-- Analysis 3: 5% VaR and CVaR of daily log returns by sector

-- Step 1: clean returns with their sector (no suspect days, no null first-day returns)
with returns as (
    select
        dc.sector,
        fdr.log_return
    from `dbt_dev.fact_daily_returns` as fdr
    join `dbt_dev.dim_company` as dc
        on fdr.ticker = dc.ticker
    where fdr.is_suspect_return = false
      and fdr.log_return is not null
),

-- Step 2: VaR = the 5th percentile per sector (the line between the worst 5% of days and the rest)
var_by_sector as (
    select
        sector,
        approx_quantiles(log_return, 100)[offset(5)] as var_5
    from returns
    group by sector
)

-- Step 3: CVaR = the average return on the days at or below VaR (the worst 5%)
select
    r.sector,
    v.var_5,
    avg(r.log_return) as cvar_5,
    count(*) as n_tail_days
from returns as r
join var_by_sector as v
    on r.sector = v.sector
where r.log_return <= v.var_5
group by r.sector, v.var_5
order by cvar_5;