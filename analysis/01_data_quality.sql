-- Data familiarity
select * from dbt_dev.dim_company
limit 10;

select * from dbt_dev.fact_daily_prices
limit 10;


-- Q1: Which companies in dim_company have no price history in fact_daily_prices?
-- Finding: 4 of 505 (UA, BF.B, MS, BRK.B). BF.B/MS/BRK.B also lack fundamentals; UA has 4 fundamentals rows.
-- Decision: keep in dim_company; caveat sector results; consider has_price_history flag.
with priced_tickers as (
    select distinct ticker
    from dbt_dev.fact_daily_prices
)
select
    c.ticker,
    c.company_name,
    c.sector
from dbt_dev.dim_company as c
left join priced_tickers as p
    on c.ticker = p.ticker
where p.ticker is null;


-- All AAPL rows in fact_daily_prices, ordered by date. Read the first and last 10 rows.
-- First 10
select
    trading_date,
    open,
    high,
    low,
    close,
    volume,
    source
from `dbt_dev.fact_daily_prices`
where ticker = 'AAPL'
order by trading_date asc
limit 10;

-- Last 10
select
    trading_date,
    open,
    high,
    low,
    close,
    volume,
    source
from `dbt_dev.fact_daily_prices`
where ticker = 'AAPL'
order by trading_date desc
limit 10;


/* Record that the bulk file's price and volume are split-adjusted (checked on AAPL's June 2014
   split), and that the bulk and live rows are on different bases, so they must never be combined
   into one price series or one return. */
select trading_date, close, volume
from `dbt_dev.fact_daily_prices`
where ticker = 'AAPL'
  and trading_date between '2014-06-02' and '2014-06-20'
order by trading_date;


-- bulk: 851,264 rows, 501 tickers, starting in early January 2010 and ending 2016-12-30.
-- api: 15 rows, 5 tickers, running from 2026-09-30 to 2026-10-09.
select
    source,
    min(trading_date) as first_date,
    max(trading_date) as last_date,
    count(distinct ticker) as tickers,
    count(*) as row_count
from `dbt_dev.fact_daily_prices`
group by source;


/* Impossible value data quality check */
with checked as (
    select
        ticker,
        trading_date,
        open,
        high,
        low,
        close,
        volume,

        high < greatest(open, close, low) as high_too_low,
        low > least(open, close, high) as low_too_high,
        least(open, high, low, close) <= 0 as price_not_positive,
        (open is null or high is null
         or low is null or close is null) as price_null,
        volume is null as volume_null,
        volume < 0 as volume_negative,
        volume = 0 as volume_zero
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
)
select *
from checked
where high_too_low or low_too_high or price_not_positive
   or price_null or volume_null or volume_negative or volume_zero
order by ticker, trading_date;


-- Count check
with checked as (
    select
        ticker,
        trading_date,
        open,
        high,
        low,
        close,
        volume,

        high < greatest(open, close, low) as high_too_low,
        low > least(open, close, high) as low_too_high,
        least(open, high, low, close) <= 0 as price_not_positive,
        (open is null or high is null
         or low is null or close is null) as price_null,
        volume is null as volume_null,
        volume < 0 as volume_negative,
        volume = 0 as volume_zero
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
)
select
    count(*)                    as total_rows,
    countif(high_too_low)       as high_too_low,
    countif(low_too_high)       as low_too_high,
    countif(price_not_positive) as price_not_positive,
    countif(price_null)         as price_null,
    countif(volume_null)        as volume_null,
    countif(volume_negative)    as volume_negative,
    countif(volume_zero)        as volume_zero
from checked;


-- Fiscal year spot check (mart: usable rows only)
select
    ticker,
    period_ending,
    extract(month from period_ending) as months,
    fiscal_year_clean,
    fiscal_year_source
from `dbt_dev.fact_fundamentals`
where ticker in ('EIX', 'IPG', 'R', 'RCL', 'SE', 'ANTM')
order by ticker, period_ending;


-- Unique ticker + fiscal_year_clean check (should return no rows)
select
    ticker,
    fiscal_year_clean,
    count(*) as n_rows
from `dbt_dev.fact_fundamentals`
group by ticker, fiscal_year_clean
having count(*) > 1;


-- Null source fiscal year by period year (staging: all 1,781 rows)
select
    extract(year from period_ending) as period_year,
    count(*) as total_rows,
    countif(fiscal_year_source is null) as null_fiscal_year_rows
from `dbt_dev.stg_fundamentals`
group by period_year
order by period_year;


-- COTY looks like wrong-company data
select
    ticker,
    period_ending,
    fiscal_year_source,
    total_revenue,
    net_income,
    total_assets
from `dbt_dev.fact_fundamentals`
where ticker = 'COTY'
order by period_ending;


-- Null checks fundamentals (staging: all 1,781 rows)
select
    countif(total_revenue is null)     as null_revenue,
    countif(net_income is null)        as null_income,
    countif(total_assets is null)      as null_assets,
    countif(total_liabilities is null) as null_liabilities,
    countif(total_equity is null)      as null_equity,
    countif(total_assets <= 0)         as below_zero_assets,
    countif(total_equity = 0)          as zero_equity,
    countif(total_liabilities = 0)     as zero_liabilities,
    count(*)                           as total_count
from `dbt_dev.stg_fundamentals`;