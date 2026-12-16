select
    ticker,
    fiscal_year_clean,
    count(*) as n_rows
from {{ ref('fact_fundamentals') }}
group by ticker, fiscal_year_clean
having count(*) > 1