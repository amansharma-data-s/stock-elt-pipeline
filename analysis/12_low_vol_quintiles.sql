-- Analysis 9: low-volatility quintiles
-- Sort stocks by volatility in 2010-2012 (formation), then compare how each group did in 2013-2016 (test).
-- Splitting the periods avoids look-ahead bias.

-- Step 1: volatility per stock in the formation period (only stocks with about the full 3 years)
with formation as (
    select
        ticker,
        stddev(log_return) * sqrt(252) as form_vol
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
      and extract(year from trading_date) between 2010 and 2012
    group by ticker
    having count(*) >= 700
),

-- Step 2: cut the stocks into 5 equal groups: 1 = calmest, 5 = wildest
quintiles as (
    select
        ticker,
        form_vol,
        ntile(5) over (order by form_vol) as quintile
    from formation
),

-- Step 3: what each stock did afterwards, in the test period
test as (
    select
        ticker,
        avg(log_return) * 252 as test_return,
        stddev(log_return) * sqrt(252) as test_vol
    from `dbt_dev.fact_daily_returns`
    where is_suspect_return = false
      and log_return is not null
      and extract(year from trading_date) between 2013 and 2016
    group by ticker
    having count(*) >= 700
)

-- Step 4: compare the five groups
select
    q.quintile,
    count(*) as n_stocks,
    avg(q.form_vol) as avg_form_vol,
    avg(t.test_return) as avg_test_return,
    avg(t.test_vol) as avg_test_vol,
    avg(t.test_return) / avg(t.test_vol) as return_per_risk
from quintiles as q
join test as t
    on q.ticker = t.ticker
group by q.quintile
order by q.quintile;