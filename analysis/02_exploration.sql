-- Phase 1 exploration: daily returns
-- Log return = ln(close / previous close), computed per ticker on bulk rows only.
-- Bulk only because the ~10-year gap between bulk and live data would create a fake return across it.
-- Run one statement at a time in the BigQuery console (each ends with a semicolon).
-- Later queries can use dbt_dev.fact_daily_returns (is_suspect_return flag) instead of the hand-typed flagged CTE.


-- Q0: AAPL daily log returns (bulk only), hand-verification
-- Check: 2010-01-05 = 0.001727, 2010-01-06 = -0.016034; first row NULL by design.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where ticker = 'AAPL'
      and source = 'bulk'
)
select
    trading_date,
    close,
    prev_close,
    safe.ln(safe_divide(close, prev_close)) as log_return
from prices
order by trading_date
limit 20;


-- Q1: pooled returns, row-count checks
-- Result: 851,264 rows, 850,763 non-null returns, 501 tickers.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
)
select
    count(*)               as total_rows,
    count(log_return)      as non_null_returns,
    count(distinct ticker) as tickers
from returns;


-- Q2: JPM check, second day's prev_close must equal first day's close
-- Result: 2010-01-05 prev_close = 42.849998.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
)
select *
from returns
where ticker = 'JPM'
  and trading_date between '2010-01-04' and '2010-01-05'
order by trading_date;


-- Q3: skew and excess kurtosis, all pooled returns
-- Result: skew -0.197, excess kurtosis 73.17 (far too high, investigate).
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
),
stats as (
    select
        avg(log_return)    as mean_ret,
        stddev(log_return) as std_ret
    from returns
),
zscore as (
    select
        safe_divide(r.log_return - s.mean_ret, s.std_ret) as z
    from returns as r
    cross join stats as s
    where r.log_return is not null
)
select
    avg(pow(z, 3))     as skew,
    avg(pow(z, 4)) - 3 as excess_kurtosis
from zscore;


-- Q4: summary stats
-- Result: min -0.965, max 1.130, mean 0.00043, std 0.0180 (extremes about z = -54 and +63).
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
)
select
    min(log_return)    as min_ret,
    max(log_return)    as max_ret,
    avg(log_return)    as mean_ret,
    stddev(log_return) as std_ret
from returns
where log_return is not null;


-- Q5: top 10 days by absolute return, with the close / prev_close ratio
-- Result: clean ratios (about 0.5, 3.0) pointed to splits and other corporate actions.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
)
select
    ticker,
    trading_date,
    close,
    prev_close,
    safe_divide(close, prev_close) as ratio,
    log_return
from returns
where log_return is not null
order by abs(log_return) desc
limit 10;


-- Q6: how many days exceed |0.4| (about 22 standard deviations)?
-- Result: 16 days from 13 tickers.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
)
select
    count(*)               as n_days,
    count(distinct ticker) as n_tickers
from returns
where abs(log_return) > 0.4;


-- Q7: list those 16 days
-- Result: 9 corporate actions (confirmed from public sources) and 7 plausible real moves.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
)
select
    ticker,
    trading_date,
    close,
    prev_close,
    safe_divide(close, prev_close) as ratio,
    log_return
from returns
where abs(log_return) > 0.4
order by abs(log_return) desc;


-- Q8: check the hand-typed list of 9 corporate-action days (INNER JOIN, expect exactly 9 rows)
-- Superseded by the dbt seed dbt_dev.corporate_actions and the is_suspect_return flag.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
),
flagged as (
    select 'UAA' as ticker, date '2012-07-10' as trading_date
    union all select 'UAA',  date '2014-04-15'
    union all select 'UAA',  date '2016-04-08'
    union all select 'EXPE', date '2011-12-21'
    union all select 'MDLZ', date '2012-10-02'
    union all select 'WY',   date '2010-07-20'
    union all select 'ARNC', date '2016-10-06'
    union all select 'EVHC', date '2016-12-02'
    union all select 'JCI',  date '2012-10-01'
)
select
    r.ticker,
    r.trading_date,
    r.close,
    r.prev_close,
    r.log_return
from returns as r
inner join flagged as f
    on r.ticker = f.ticker
   and r.trading_date = f.trading_date
order by r.ticker, r.trading_date;


-- Q9: skew and excess kurtosis without the 9 confirmed days (LEFT JOIN, keep rows with no match)
-- Result: 850,754 returns, skew -0.258, excess kurtosis 15.80 (down from 73.17).
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
),
flagged as (
    select 'UAA' as ticker, date '2012-07-10' as trading_date
    union all select 'UAA',  date '2014-04-15'
    union all select 'UAA',  date '2016-04-08'
    union all select 'EXPE', date '2011-12-21'
    union all select 'MDLZ', date '2012-10-02'
    union all select 'WY',   date '2010-07-20'
    union all select 'ARNC', date '2016-10-06'
    union all select 'EVHC', date '2016-12-02'
    union all select 'JCI',  date '2012-10-01'
),
cleaned as (
    select
        r.ticker,
        r.trading_date,
        r.log_return
    from returns as r
    left join flagged as f
        on r.ticker = f.ticker
       and r.trading_date = f.trading_date
    where f.ticker is null
      and r.log_return is not null
),
stats as (
    select
        avg(log_return)    as mean_ret,
        stddev(log_return) as std_ret
    from cleaned
),
zscore as (
    select
        c.ticker,
        c.trading_date,
        safe_divide(c.log_return - s.mean_ret, s.std_ret) as z
    from cleaned as c
    cross join stats as s
)
select
    count(*)               as n_returns,
    avg(pow(z, 3))         as skew,
    avg(pow(z, 4)) - 3     as excess_kurtosis
from zscore;


-- Q10: days beyond 3 standard deviations (confirmed days excluded)
-- Result: 12,780 of 850,754 days = 1.50%, versus about 0.27% (roughly 2,300 days) for a normal curve.
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
),
flagged as (
    select 'UAA' as ticker, date '2012-07-10' as trading_date
    union all select 'UAA',  date '2014-04-15'
    union all select 'UAA',  date '2016-04-08'
    union all select 'EXPE', date '2011-12-21'
    union all select 'MDLZ', date '2012-10-02'
    union all select 'WY',   date '2010-07-20'
    union all select 'ARNC', date '2016-10-06'
    union all select 'EVHC', date '2016-12-02'
    union all select 'JCI',  date '2012-10-01'
),
cleaned as (
    select
        r.ticker,
        r.trading_date,
        r.log_return
    from returns as r
    left join flagged as f
        on r.ticker = f.ticker
       and r.trading_date = f.trading_date
    where f.ticker is null
      and r.log_return is not null
),
stats as (
    select
        avg(log_return)    as mean_ret,
        stddev(log_return) as std_ret
    from cleaned
),
zscore as (
    select
        c.ticker,
        c.trading_date,
        safe_divide(c.log_return - s.mean_ret, s.std_ret) as z
    from cleaned as c
    cross join stats as s
)
select
    count(*)                                              as total_days,
    countif(abs(z) > 3)                                   as extreme_days,
    safe_divide(countif(abs(z) > 3), count(*))            as extreme_share
from zscore;


-- Q11: which dates have the most extreme tickers? (top 10)
-- Result: clusters on market-wide events (Aug 2011: 2011-08-08 had 385 of 501 tickers beyond 3 std; Brexit 2016-06-24).
with prices as (
    select
        ticker,
        trading_date,
        close,
        lag(close) over (partition by ticker order by trading_date) as prev_close
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
),
returns as (
    select
        ticker,
        trading_date,
        close,
        prev_close,
        safe.ln(safe_divide(close, prev_close)) as log_return
    from prices
),
flagged as (
    select 'UAA' as ticker, date '2012-07-10' as trading_date
    union all select 'UAA',  date '2014-04-15'
    union all select 'UAA',  date '2016-04-08'
    union all select 'EXPE', date '2011-12-21'
    union all select 'MDLZ', date '2012-10-02'
    union all select 'WY',   date '2010-07-20'
    union all select 'ARNC', date '2016-10-06'
    union all select 'EVHC', date '2016-12-02'
    union all select 'JCI',  date '2012-10-01'
),
cleaned as (
    select
        r.ticker,
        r.trading_date,
        r.log_return
    from returns as r
    left join flagged as f
        on r.ticker = f.ticker
       and r.trading_date = f.trading_date
    where f.ticker is null
      and r.log_return is not null
),
stats as (
    select
        avg(log_return)    as mean_ret,
        stddev(log_return) as std_ret
    from cleaned
),
zscore as (
    select
        c.ticker,
        c.trading_date,
        safe_divide(c.log_return - s.mean_ret, s.std_ret) as z
    from cleaned as c
    cross join stats as s
)
select
    trading_date,
    count(*) as number_of_extreme_tickers_that_day
from zscore
where abs(z) > 3
group by trading_date
order by count(*) desc
limit 10;

-- date gaps too see how many rows per date gaps falls in
with dates as (
select 
ticker ,
trading_date as curr_date,
lag(trading_date) over (partition by ticker order by trading_date) AS prev_date
From `dbt_dev.fact_daily_prices`
where source = 'bulk')
select 
date_diff(curr_date,prev_date,day) as gaps,
count(*) as Row_count
from dates
group by gaps
order by gaps desc




select
  ticker,
  min(trading_date) as min_date,
  max(trading_date) as max_date,
  count(*) as row_count
  from `dbt_dev.fact_daily_prices`
  where source = 'bulk'
  group by ticker
  order by row_count desc;


  
with  dates as(
select 
trading_date,
lag(trading_date) over (partition by ticker order by trading_date) as prev_date,
date_diff(trading_date,lag(trading_date) over (partition by ticker order by trading_date),day)as diff_date
from `dbt_dev.fact_daily_prices`
where source = 'bulk'
)select 
dates.trading_date,
prev_date,
count(*) as date_count
from dates
where diff_date >=5
group by dates.trading_date, prev_date