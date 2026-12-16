{{ config(materialized='view') }}

with source as (
    select * from {{ source('raw', 'securities') }}
),

renamed as (
    select
        Ticker_symbol as ticker,
        Security as company_name,
        SEC_filings as sec_filings_url,
        GICS_Sector as sector,
        GICS_Sub_Industry as sub_industry,
        Address_of_Headquarters as headquarters_address,
        safe_cast(Date_first_added as date) as date_first_added,
        CIK as cik
    from source
)

select * from renamed