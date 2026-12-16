--Data familarity
select* from dbt_dev.dim_company 
limit 10

select * from dbt_dev.fact_daily_prices
limit 10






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
where p.ticker is null

--ll AAPL rows in fact_daily_prices, ordered by date. Read the first and last 10 rows.

select trading_date,
    open,
    high,
    low,
    close,
    volume,
 source
from `dbt_dev.fact_daily_prices`
where ticker = 'AAPL'
order by trading_date asc
limit 10

/*record that the bulk file’s price and volume are split-adjusted (checked on AAPL’s June 2014
 split), and that the bulk and live rows are on different bases, so they must never be combined 
 into one price series or one return.*/
select trading_date, close, volume
from `dbt_dev.fact_daily_prices`
where ticker = 'AAPL'
  and trading_date between '2014-06-02' and '2014-06-20'
order by trading_date

-- bulk: 851,264 rows, 501 tickers, starting in early January 2010 and ending 2016-12-30.
--api: 15 rows, 5 tickers, running from 2026-09-30 to 2026-10-09.
select
    source,
    min(trading_date) as first_date,
    max(trading_date) as last_date,
    count(distinct ticker) as tickers,
    count(*) as row_count
from `dbt_dev.fact_daily_prices`
group by source

/*Impossible value data quality check*/
with checked as (
    select
        ticker,
        trading_date,
        open,
        high,
        low,
        close,
        volume,

        high < greatest(open, close, low)  as high_too_low,
        low  > least(open, close, high) as low_too_high,
        least(open, high, low, close) <= 0 as price_not_positive,
        (open is null or high is null
         or low is null or close is null) as  price_null,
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


-- count check
with checked as (
    select
        ticker,
        trading_date,
        open,
        high,
        low,
        close,
        volume,

        high < greatest(open, close, low)  as high_too_low,
        low  > least(open, close, high) as low_too_high,
        least(open, high, low, close) <= 0 as price_not_positive,
        (open is null or high is null
         or low is null or close is null) as  price_null,
        volume is null as volume_null,
        volume < 0 as volume_negative,
        volume = 0 as volume_zero
    from `dbt_dev.fact_daily_prices`
    where source = 'bulk'
)
select
    count(*)                      as total_rows,
    countif(high_too_low)         as high_too_low,
    countif(low_too_high)         as low_too_high,
    countif(price_not_positive)   as price_not_positive,
    countif(price_null)           as price_null,
    countif(volume_null)          as volume_null,
    countif(volume_negative)      as volume_negative,
    countif(volume_zero)          as volume_zero
from checked;


with checked as (
    select
        ticker,
        trading_date,
        open,
        high,
        low,
        close,
        lag(close) over(partition by ticker order by trading_date ) as Prevclose,
        volume,

        high <greatest(open, close, low)  as high_too_low,
        low  > least(open, close, high) as low_too_high,
        least(open, high, low, close) <= 0 as price_not_positive,
        (open is null or high is null
         or low is null or close is null) as  price_null,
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


--
select 
ticker,
period_ending,
fiscal_year,
case
when extract(Month from period_ending) <= 5 then extract(year from period_ending)-1
else  extract(year from period_ending)
end  as real_fiscal_year
from `dbt_dev.fact_fundamentals`
where ticker = 'PG'or ticker = 'ILMN'  or ticker = 'ULTA' or ticker = 'SIG' or ticker = 'NWS' or ticker = 'CCL' or ticker = 'QRVO'

with finacial_year_data as (
select 
ticker,
period_ending,
fiscal_year,
case
when extract(Month from period_ending) <= 5 then extract(year from period_ending)-1
else  extract(year from period_ending)
end  as real_fiscal_year
from `dbt_dev.fact_fundamentals`)
--where ticker = 'PG'or ticker = 'ILMN'  or ticker = 'ULTA' or ticker = 'SIG' or ticker = 'NWS' or ticker = 'CCl' or ticker = 'QRVO
select 
ticker,
period_ending,
extract(month from period_ending) as Months,
real_fiscal_year,
fiscal_year
from finacial_year_data
where ticker in ('EIX', 'IPG', 'R', 'RCL', 'SE', 'ANTM')
order by ticker , period_ending;

with fy as (
    select
        ticker,
        period_ending,
        case
            when extract(month from period_ending) <= 5
                then extract(year from period_ending) - 1
            else extract(year from period_ending)
        end as real_fiscal_year
    from `dbt_dev.fact_fundamentals`
)
select
    ticker,
    real_fiscal_year,
    count(*) as n_rows
from fy
group by ticker, real_fiscal_year
having count(*) > 1;

select
    extract(year from period_ending)  as period_year,
    count(*)                          as total_rows,
    countif(fiscal_year is null)      as null_fiscal_year_rows
from `dbt_dev.fact_fundamentals`
group by period_year
order by period_year;

select
    ticker,
    period_ending,
    fiscal_year,
    total_revenue,
    net_income,
    total_assets
from `dbt_dev.fact_fundamentals`
where ticker = 'COTY'
order by period_ending;


--Nul checks fundamentals
select 
countif( total_revenue is null) nullRevenue,
countif( net_income is null) nullIncome,
countif(total_assets is null) nullAssets,
countif(total_liabilities is null) nullLiabilities,
countif(total_equity is null) nullEquity,
countif(total_assets <=0) as belowZeroAssets,
countif(total_equity =0) zeroEquity,
countif(total_liabilities =0) zeroliabilities,
count(*) total_count 
from `dbt_dev.fact_fundamentals` 