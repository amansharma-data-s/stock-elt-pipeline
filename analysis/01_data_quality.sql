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


