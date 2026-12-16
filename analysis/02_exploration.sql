-- Phase 1 exploration: daily returns
-- Log return = ln(close / previous close), computed per ticker on bulk rows only.
-- Bulk only because the 2016 to 2026 gap would create a fake return across it.

-- Stage 1: AAPL daily log returns (bulk only)
-- Check: hand-verified on 2010-01-05 (0.001727) and 2010-01-06 (-0.016034); first row NULL by design.
-- Check2: row counts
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
from prices ),
stats as (
  select 
  AVG(log_return) as mean_ret,
  stddev(log_return) as std_ret
  from returns 
),
zscore as(
select
r.log_return ,
s.mean_ret,
s.std_ret,
safe_divide(r.log_return - s.mean_ret ,s.std_ret) as z
from returns as r
cross join stats as s
where r.log_return is not null)
select 
avg(pow(z,3)) as skew,
avg(pow(z,4))-3 as kurtosis
from zscore;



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
count(*),
count(distinct ticker)
from returns 
where ABS(log_return) > 0.4;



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
safe_divide(close,prev_close) as ratio,
log_return
from returns 
where ABS(log_return) > 0.4
ORDER BY abs(log_return)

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
order by r.ticker, r.trading_date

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
,
cleaned as (
    select r.log_return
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
        safe_divide(c.log_return - s.mean_ret, s.std_ret) as z
    from cleaned as c
    cross join stats as s
)
select
    count(*)                 as n_returns,
    avg(pow(z, 3))           as skew,
    avg(pow(z, 4)) - 3       as kurtosis
from zscore

/*The extreme days are 12,780 out of 850,754, which is
 1.50% (the third column shows it as 0.0150).
A normal curve would give about 0.27%, roughly
 2,300 days. You have about 5.6 times more extreme
  days than a bell curve predicts. That’s the fat
   tails the kurtosis of 15.8 was describing, now shown 
   as a count. The two numbers tell the same story.*/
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
,
cleaned as (
    select 
    r.log_return,
    r.ticker,
    r.trading_date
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
        ticker,
        trading_date,
        safe_divide(c.log_return - s.mean_ret, s.std_ret) as z
    from cleaned as c
    cross join stats as s
)
select
    count(*) as total_days,
    countif(abs(zscore.z)>3) as extreme_days,
    safe_divide(countif(abs(zscore.z)>3),count(*))  
from zscore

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
,
cleaned as (
    select 
    r.log_return,
    r.ticker,
    r.trading_date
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
        ticker,
        trading_date,
        safe_divide(c.log_return - s.mean_ret, s.std_ret) as z
    from cleaned as c
    cross join stats as s
)
select
trading_date ,
count(*) as number_of_extreme_tickers_that_day
from zscore
where abs(z)>3
group by trading_date
order by count(*) desc
limit 10