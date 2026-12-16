## Findings

These findings come from the 9 analyses in `analysis/`. They cover 501 S&P 500 stocks, daily prices from 2010 to 2016. Returns on the nine confirmed corporate-action days (splits, spin-offs) are excluded. All results describe this period and this set of stocks. They are not predictions.

### 1. Risk differs a lot by sector, and 2011 and 2016 were the stormy years
- Annualized volatility ranged from 14% (Utilities, 2012) to 49% (Energy, 2016).
- Utilities and Consumer Staples were the calmest sectors every year. Energy was the wildest in most years.
- 2011 was the peak year for most sectors (the August 2011 sell-off). Energy had a second, longer period of high volatility in 2015 and 2016.

### 2. The worst falls were concentrated in commodity stocks
- The deepest peak-to-bottom falls were CHK (-95%), FCX (-94%), FSLR (-93%), RIG (-91%) and SWN (-90%).
- 9 of the 20 deepest drawdowns were Energy stocks, and 3 more were Materials. This coincides with the 2014 to 2016 fall in commodity prices.

### 3. Bad days are worse than a normal distribution would predict
- On the worst 5% of days, the average loss was about 1.5 to 1.6 times the loss at the 5% threshold in every sector. A normal distribution gives about 1.25.
- Energy had the largest tail losses (average -5.4% on its worst days) and Utilities the smallest (-2.8%).
- This agrees with the earlier finding that returns have fat tails (excess kurtosis 15.8 once corporate-action days are removed).

### 4. Sectors moved together, and no sector hedged a crash
- Correlations between sector returns ranged from 0.49 (Energy and Utilities) to 0.92 (Consumer Discretionary and Industrials). None was negative.
- On the worst 5% of market days (89 days), 24 of 55 sector pairs became more correlated and 31 became less correlated.
- The defensive sectors (Utilities, Health Care, Consumer Staples, Telecom) moved together more in a crash than on normal days. For example, Health Care and Telecom went from 0.48 to 0.64.
- Energy became less tied to the other sectors, for example Energy and Industrials went from 0.68 to 0.47.
- Changes smaller than about 0.05 are within noise, because the stress sample is small.

### 5. Beta follows the same ranking as volatility
- Average beta against an equal-weighted market of the same stocks: Energy 1.29, Financials 1.19, Materials 1.10, down to Consumer Staples 0.61 and Utilities 0.58.
- Stocks within a sector vary widely (Industrials ran from 0.58 to 1.95), so a stock's sector is only a rough guide to its beta.

### 6. Debt did not explain risk, profitability explained a little
- Across 438 companies, debt-to-equity had almost no link with volatility (0.00) or beta (-0.03). The result was the same without Financials.
- After removing six companies with extreme ratios (debt-to-equity of 20 or more), the link with beta was -0.12. This is weak, and higher debt went with lower beta, not higher.
- Net margin had the clearest link: higher margins went with lower volatility (-0.27) and lower beta (-0.17). This explains only about 7% of the differences in volatility.
- These are associations in the same period, not evidence that margins or debt cause risk.

### 7. Calmer stocks earned about as much as wilder stocks
- I sorted stocks into five groups by volatility in 2010 to 2012, then measured each group in 2013 to 2016.
- The calmest group earned 11.2% a year (log return) with 18% volatility. The wildest earned 12.5% with 33% volatility.
- Return per unit of risk was highest for the two calmest groups (0.62) and lowest for the fourth (0.33). Higher risk was not paid with higher return in this sample.

## Limits
- **Survivorship bias:** the stocks are today's index members, so companies that failed or were removed are missing. This flatters the results, most likely for the wild stocks.
- **One period:** 2010 to 2016 only, with one split into formation and test years.
- **Price data:** bulk prices cover 2010 to 2016. Nine corporate actions were found and flagged. Smaller ones may remain unreviewed.
- **Fundamentals are thin:** at most four yearly rows per company, averaged into one value per company. Source `fiscal_year` was unreliable, so a year was derived from the period end date.
- **Sector and market figures are equal-weighted averages** of the stocks, not index-weighted. Telecommunications Services has only 5 stocks, so its numbers are less stable.
- **Simplifications:** quintile returns are log returns, with no trading costs and a risk-free rate of 0.