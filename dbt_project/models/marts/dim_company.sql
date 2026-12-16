{{ config(materialized='table') }}

select
    ticker,
    company_name,
    sector,
    sub_industry,
    headquarters_address,
    date_first_added,
    cik
from {{ ref('stg_securities') }}