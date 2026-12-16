# Design decisions and open items

## Open: two price bases in fact_daily_prices
- Bulk rows (2010 to 2016-12-30) are split-adjusted only up to when the dataset was made. Live API rows (2026) are on today's basis, which includes later splits such as AAPL's 2020 4-for-1.
- Never compute returns or draw one price line across the gap. Always filter by source.
- Options: (1) keep one table and always filter, (2) split into history and recent models, (3) add a dbt test or flag.

## Decided: flag unadjusted corporate actions (seed + is_suspect_return)

### Problem
- Pooled daily log returns (850,763 returns, 501 tickers, bulk rows only) gave excess kurtosis 73.17. A normal curve gives 0, and daily stock returns are fat-tailed but I expected something in the low tens at most.
- The extremes were far out: min -0.965 and max +1.130, about z = -54 and +63.

### What I found
- Only 16 days (13 tickers) had |log return| > 0.4 (about 22 standard deviations).
- Their close / prev_close ratios were round numbers (about 0.5 and 3.0). Real market moves rarely land on round ratios, but splits do.
- I checked each of the 16 against public sources. Nine were corporate actions where the price basis changed: UAA x3 (splits and a share-class dividend), EXPE (spin-off with a reverse split), MDLZ (spin-off), WY (special dividend), ARNC (reverse split), EVHC (merger, ticker series spliced across two companies) and JCI (split, about 2.01-for-1).
- The other seven looked like real moves (earnings, trial results, a sector-wide day). I judged these plausible but did not verify each one.

### Decision
- A dbt seed (`seeds/corporate_actions.csv`) holds the nine confirmed ticker + date pairs with an event type.
- `fact_daily_returns` joins to the seed and adds `is_suspect_return` and `corporate_action_type`.
- Tests: not_null on ticker, trading_date and is_suspect_return, a relationships test to dim_company, and a singular test that fails if any seed row matches no return (I confirmed it fails on a wrong date).

### Why a flag and not deleting rows
- The price on a split day is real, but the return computed across it is not: the share count changed and nobody lost money. The problem is a missing adjustment, not bad data.
- Deleting every large move (or using a cutoff alone) would also remove the seven real events. Those belong in the tail statistics.
- A flag keeps every row, is reversible, and records why each day was excluded.

### Alternatives I didn't use alone
- **Cutoff on return size (|r| > 0.4):** good for diagnosis (kurtosis fell to 12.75) but it removes real moves and misses smaller corporate actions.
- **Rule using ratio and volume shift:** ratios of real and fake events overlap (ENDP 0.61 and MDLZ 0.66), and volume behavior is unproven here. I only trust it as a way to propose candidates for review.

### Evidence
- Excess kurtosis 73.17 (all returns) vs 15.80 (nine confirmed days excluded, 850,754 returns). Skew -0.197 vs -0.258.
- Sources: company press releases and SEC filings (Mondelez, Weyerhaeuser, Alcoa/Arconic, Expedia, Envision) and stock-split history sites (JCI, UAA).
- Numbers that tied out: WY prev_close 41.83 and UAA 2016 prev_close 85.97 matched my table exactly, and EVHC's 0.334 exchange ratio fits the price change.
- The remaining tails look real: on 2011-08-08, 385 of 501 stocks moved beyond 3 standard deviations on the same day, and 1.50% of days exceed 3 std against about 0.27% for a normal curve.

### Weakness
- The seed only covers days I confirmed. Corporate actions with smaller price effects (for example a 4-for-3 split gives about -0.29) sit below the 0.4 cutoff and have not been reviewed.
- The seven large moves I kept were judged real from context, not individually verified.
- The bulk file's "split-adjusted" label is only partly true: UAA's three events and JCI's 2012 split were never adjusted. Source prices also differ from my table by constant factors before some events, which suggests inconsistent adjustment (an inference, not verified).

### Revisit
- Before building the Streamlit dashboard, and before writing the README.
- Build a rule (large move, round ratio, volume level shift) that lists candidates for review, and add confirmed ones to the seed.
- Add a dbt test or warning when the rule finds a candidate that is not in the seed.
- Look at the 0.2 to 0.4 range for unreviewed corporate actions.