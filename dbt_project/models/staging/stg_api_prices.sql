{{ config(materialized='view') }}

with source as (
    select * from {{ source('raw', 'api_prices') }}
),

renamed as (
    select
        ticker,
        safe_cast(trading_date as date) as trading_date,
        open,
        high,
        low,
        close,
        volume,
        previous_close,
        change,
        safe_cast(replace(change_percent, '%', '') as numeric) as change_percent
    from source
)

select * from renamed