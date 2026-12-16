{{ config(materialized='view') }}

with source as (
    select * from {{ source('raw', 'prices') }}
),

renamed as (
    select
        safe_cast(date as date) as trading_date,
        symbol as ticker,
        open,
        high,
        low,
        close,
        safe_cast(volume as int64) as volume
    from source
)

select * from renamed