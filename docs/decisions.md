# Design decisions and open items

## Open: two price bases in fact_daily_prices

Bulk rows (2010 to 2016-12-30) and live API rows (2026) are on different price bases. Live rows are on today's basis, which includes later splits such as AAPL's 2020 4-for-1.

The bulk file is also not fully split-adjusted inside its own period: UAA's three events, JCI's 2012 split and others were never adjusted (see the corporate actions entry below). Prices from public sources also differ from my table by constant factors before some events, which suggests inconsistent adjustment (an inference, not verified).

Never compute returns or draw one price line across the gap. Always filter by source.

Options:

1. Keep one table and always filter.
2. Split into history and recent models.
3. Add a dbt test or flag.

Option 3 is done for the nine confirmed corporate actions inside the bulk data. The gap between bulk and live is still handled only by filtering.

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

- Cutoff on return size (|r| > 0.4): good for diagnosis (kurtosis fell to 12.75) but it removes real moves and misses smaller corporate actions.
- Rule using ratio and volume shift: ratios of real and fake events overlap (ENDP 0.61 and MDLZ 0.66), and volume behavior is unproven here. I only trust it as a way to propose candidates for review.

### Evidence

- Excess kurtosis 73.17 (all returns) vs 15.80 (nine confirmed days excluded, 850,754 returns). Skew -0.197 vs -0.258.
- Sources: company press releases and SEC filings (Mondelez, Weyerhaeuser, Alcoa/Arconic, Expedia, Envision) and stock-split history sites (JCI, UAA).
- Numbers that tied out: WY prev_close 41.83 and UAA 2016 prev_close 85.97 matched my table exactly, and EVHC's 0.334 exchange ratio fits the price change.
- The remaining tails look real: on 2011-08-08, 385 of 501 stocks moved beyond 3 standard deviations on the same day, and 1.50% of days exceed 3 std against about 0.27% for a normal curve.

### Weakness

- The seed only covers days I confirmed. Corporate actions with smaller price effects (for example a 4-for-3 split gives about -0.29) sit below the 0.4 cutoff and have not been reviewed.
- The seven large moves I kept were judged real from context, not individually verified.
- The bulk file's "split-adjusted" label is only partly true (see the price bases entry above).

### Revisit (parked)

Not done before the README. The README lists smaller unreviewed corporate actions as a known limit.

- Build a rule (large move, round ratio, volume level shift) that lists candidates for review, and add confirmed ones to the seed.
- Add a dbt test or warning when the rule finds a candidate that is not in the seed.
- Look at the 0.2 to 0.4 range for unreviewed corporate actions.

## Checked: gaps, coverage and impossible values in bulk prices

- **Gaps:** 467 tickers have all 1,762 market days. 34 tickers start late and none end early. Each ticker's row count equals the number of market days from its first date to the end. The only gap of 5 or more days is the Hurricane Sandy closure (2012-10-26 to 2012-10-31, 470 tickers), so every return is a true one-trading-day return.
- **Impossible values:** no high below low, no non-positive prices, no nulls.
- **Zero volume:** 21 rows have zero volume, with open = high = low = close = the previous day's close (17 are CHTR in 2010, the rest CB, SNI and VRTX). These are carried-forward prices, and their return is exactly 0 by construction.
- **Decision:** leave them in and note the limitation. They are 0.0025% of rows, so tail and volatility statistics are barely affected, but volume-based measures and CHTR's 2010 volatility would be.
- **Limit:** "market days" comes from my own table, so a day missing for every ticker at once would not show up. I still need to compare 1,762 with the real NYSE trading-day count for 2010 to 2016.

## Decided and built: derive fiscal_year_clean from period_ending

### Problem

fact_fundamentals.fiscal_year (1,781 rows) has four separate problems:

- 173 nulls: 107 with a 2016 period end (about half of those rows), 61 in 2012 to 2015, and 5 others (COTY and one ILMN row).
- One invalid value: 1215 (IPG, period ending 2015-12-31, looks like "12/15").
- Five repeated labels: on consecutive December 31 year-ends the label repeats the previous year's (EIX 2013, ANTM 2014, R 2014, RCL 2015, SE 2015). This looks like a copy-down error.
- Mixed conventions for year-ends in January to May: the source labels some companies by the calendar year the period ends in (SIG, ULTA, QRVO) and others by the year most of it fell in (ILMN).

### Decision

- stg_fundamentals derives fiscal_year_clean from period_ending: the year of the period end, minus 1 if the month is 1 to 5. The source column is kept as fiscal_year_source.
- Period ends run from 2012-01 to 2017-01, so the derived years run from 2011 to 2016. (My earlier plan said 2012 to 2016, which was wrong.)
- stg_fundamentals keeps all 1,781 rows and adds dq_issue (first match wins) and is_usable.
- fact_fundamentals keeps only is_usable rows: 1,777.

| dq_issue | rows | usable |
|---|---|---|
| none (clean) | 1,607 | yes |
| null_source_year | 169 | yes |
| invalid_source_year | 1 | yes |
| period_out_of_range | 4 | no |

A null or invalid source year does not make a row unusable, because fiscal_year_clean does not use it. Only an untrustworthy period_ending does.

### COTY

The four period_out_of_range rows are COTY's (period endings 2003, 2004, 2006, 2007). The amounts don't look like Coty's (revenue from 1.6 million to 99.6 million, net income negative every year). My hypothesis is data from a different entity under the same ticker, not verified. They are excluded from the mart and stay visible in staging.

### Tests

- not_null and accepted_values (2011 to 2016) on fact_fundamentals.fiscal_year_clean.
- Singular test assert_fiscal_year_unique_per_ticker (no ticker has the same derived year twice). It passes.
- 6 unit tests on stg_fundamentals (staging_schema.yml): May and June boundary, January, and each dq_issue value.

### Why not use the source label

Four separate problems, each with evidence, and the rule gives every company one convention (a period ending in February 2013 is mostly 2012 activity).

### Weakness

For most January to May year-ends the derived year is one lower than the source label (for example a fiscal year ending March 2014 becomes 2013, while the company calls it fiscal 2014). The rule is consistent, but it is not each company's own naming.

### Checked: nulls and the accounting equation

- No nulls in the key columns (revenue, net income, assets, liabilities, equity).
- 13 rows are more than 1% off on assets = liabilities + equity, with constant gaps by company. assert_balance_sheet_balances warns on them (warn above 0, error above 50). I left them in.

### Open

- Coverage: 8 tickers have fewer than 4 fundamentals rows. Six are 2015 listings (CSRA, HPE, PYPL, QRVO, WRK, NAVI). AVGO and MYL have full price history but only 2 years of fundamentals, and I haven't explained that.
- Fundamentals are at most 4 annual observations per company, so they suit cross-section comparisons better than per-company trends.
- Coverage: 4 securities (BF.B, BRK.B, MS, UA) have no price rows in the bulk data and are excluded. I haven't checked whether this is missing source data or a ticker-format mismatch.

## Rebuilding after BigQuery sandbox expiry

The project runs on the BigQuery sandbox, which deletes tables after 60 days. To rebuild everything:

1. `python extract/bulk_loader.py` (reloads raw prices, fundamentals, securities)
2. `python extract/api_extractor.py` (appends the latest API quotes)
3. From `dbt_project/`: `dbt seed`, `dbt run`, `dbt test`

If a model fails with a sandbox expiration error, delete the old table in the console and rerun `dbt run`.