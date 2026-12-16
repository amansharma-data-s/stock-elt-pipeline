select
    ca.ticker,
    ca.trading_date
from {{ ref('corporate_actions') }} as ca
left join {{ ref('fact_daily_returns') }} as fdr
    on ca.ticker = fdr.ticker
   and ca.trading_date = fdr.trading_date
where fdr.ticker is null