# Design decisions and open items

## Open: two price bases in fact_daily_prices
- Bulk rows (2010 to 2016-12-30) are split-adjusted only up to when the dataset was made. Live API rows (2026) are on today's basis, which includes later splits such as AAPL's 2020 4-for-1.
- Never compute returns or draw one price line across the gap. Always filter by source.
- Options: (1) keep one table and always filter, (2) split into history and recent models, (3) add a dbt test or flag.
- Revisit: before building the Streamlit dashboard, and before writing the README.
