{{ config(materialized='table') }}

select *
from {{ ref('stg_fundamentals') }}
where is_usable = true