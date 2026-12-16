{{ config(materialized='table') }}

with historical as (
    select
        trading_date,
        ticker,
        open,
        high,
        low,
        close,
        volume,
        'bulk' as source
    from {{ ref('stg_prices') }}
),

live as (
    select
        trading_date,
        ticker,
        open,
        high,
        low,
        close,
        volume,
        'api' as source
    from {{ ref('stg_api_prices') }}
),

combined as (
    select * from historical
    union all
    select * from live
),

deduped as (
    select
        *,
        row_number() over (
            partition by ticker, trading_date
            order by case when source = 'api' then 1 else 2 end
        ) as row_num
    from combined
)

select
    ticker,
    trading_date,
    open,
    high,
    low,
    close,
    volume,
    source
from deduped
where row_num = 1