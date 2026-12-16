-- Analysis 4.1: 60-day rolling volatility by sector (equal-weighted sector return)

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
),

-- Step 2: for each day, look at the last 60 days of that sector and measure the swing
rolling as (
    select
        sector,
        trading_date,
        stddev(sector_return)
            over (partition by sector order by trading_date
                  rows between 59 preceding and current row) * sqrt(252) as vol_60d,
        count(*)
            over (partition by sector order by trading_date
                  rows between 59 preceding and current row) as days_in_window
    from daily
)

-- Step 3: keep only full windows, and look at Energy first
select
    sector,
    trading_date,
    vol_60d
from rolling
where days_in_window = 60
  and sector = 'Energy'
order by trading_date;

-- Analysis 4.2: 60-day rolling volatility by sector, summarized by year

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
),

-- Step 2: for each day, look at the last 60 days of that sector and measure the swing
rolling as (
    select
        sector,
        trading_date,
        stddev(sector_return)
            over (partition by sector order by trading_date
                  rows between 59 preceding and current row) * sqrt(252) as vol_60d,
        count(*)
            over (partition by sector order by trading_date
                  rows between 59 preceding and current row) as days_in_window
    from daily
)

-- Step 3: one row per year for Energy: calmest, average and stormiest stretch
select
    extract(year from trading_date) as year,
    min(vol_60d) as lowest_vol,
    avg(vol_60d) as avg_vol,
    max(vol_60d) as highest_vol
from rolling
where days_in_window = 60
  and sector = 'Energy'
group by year
order by year;