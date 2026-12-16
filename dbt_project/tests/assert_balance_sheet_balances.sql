{{ config(severity='error', warn_if='>0', error_if='>50') }}

-- Accounting equation: total_assets should equal total_liabilities + total_equity.
-- A gap above 1% of assets is flagged. 13 of 1,781 rows exceed 1% today
-- (AAL, PCAR, CHK, WHR, LRCX): items that appear in neither liabilities nor equity,
-- such as non-controlling interest. Warn on any, stop the build above 50.

select
    ticker,
    period_ending,
    total_assets,
    total_liabilities,
    total_equity,
    total_assets - (total_liabilities + total_equity) as gap,
    abs(safe_divide(
        total_assets - (total_liabilities + total_equity),
        total_assets
    )) as gap_share
from {{ ref('fact_fundamentals') }}
where abs(safe_divide(
        total_assets - (total_liabilities + total_equity),
        total_assets
    )) > 0.01