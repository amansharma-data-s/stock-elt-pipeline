-- Analysis 5: correlation of daily returns between every pair of sectors

-- Step 1: one return per sector per day = the average of that sector's stocks
with daily as (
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
)

-- Step 2: put two sectors side by side on the same day, then measure how they move together
select
    a.sector as sector_a,
    b.sector as sector_b,
    corr(a.sector_return, b.sector_return) as correlation,
    count(*) as n_days
from daily as a
join daily as b
    on a.trading_date = b.trading_date   -- same day
   and a.sector < b.sector               -- each pair once, no self-pairs
group by sector_a, sector_b
order by correlation desc;