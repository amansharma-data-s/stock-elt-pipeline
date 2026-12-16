{{config(materialized='view') }}
with source as (
    select * from {{ source('raw', 'fundamentals') }}
),
renamed as (
    select
        Ticker_Symbol as ticker,
        safe_cast(Period_Ending as date) as period_ending,
        safe_cast(For_Year as int64) as fiscal_year,

   -- Income statement
        Total_Revenue as total_revenue,
        Cost_of_Revenue as cost_of_revenue,
        Gross_Profit as gross_profit,
        Research_and_Development as research_and_development,
Sales_General_and_Admin_ as sg_and_a,
        Operating_Income as operating_income,
        Earnings_Before_Interest_and_Tax as ebit,
        Earnings_Before_Tax as earnings_before_tax,
        Income_Tax as income_tax,
        Net_Income as net_income,

        -- Pre-computed margins (source-provided, for reference/comparison)
        Gross_Margin as gross_margin,
        Operating_Margin as operating_margin,
        Profit_Margin as profit_margin,
        Pre_Tax_Margin as pre_tax_margin,
        After_Tax_ROE as after_tax_roe,

        -- Balance sheet
        Total_Assets as total_assets,
        Total_Current_Assets as total_current_assets,
        Total_Liabilities as total_liabilities,
        Total_Current_Liabilities as total_current_liabilities,
        Total_Equity as total_equity,
        Cash_and_Cash_Equivalents as cash_and_equivalents,
        Accounts_Receivable as accounts_receivable,
        Accounts_Payable as accounts_payable,
        Inventory as inventory,
        Long_Term_Debt as long_term_debt,
        Retained_Earnings as retained_earnings,

        -- Cash flow
        Net_Cash_Flow as net_cash_flow,
        Net_Cash_Flow_Operating as net_cash_flow_operating,
        Net_Cash_Flows_Investing as net_cash_flow_investing,
        Net_Cash_Flows_Financing as net_cash_flow_financing,
        Capital_Expenditures as capital_expenditures,

        -- Liquidity ratios
        Current_Ratio as current_ratio,
        Quick_Ratio as quick_ratio,
        Cash_Ratio as cash_ratio,

        -- Per share
        Earnings_Per_Share as earnings_per_share,
        Estimated_Shares_Outstanding as estimated_shares_outstanding

    from source
),

-- Data-quality logic. The source fiscal_year is unreliable (173 nulls, one value of 1215,
-- repeated labels, mixed conventions for Jan-May year-ends), so a consistent year is derived
-- from period_ending: the year of the period end, minus 1 if it ends in January to May.
classified as (
    select
        * except (fiscal_year),

        fiscal_year as fiscal_year_source,

        case
            when extract(month from period_ending) <= 5
                then extract(year from period_ending) - 1
            else extract(year from period_ending)
        end as fiscal_year_clean,

        -- First matching condition wins.
        case
            when period_ending is null
                then 'null_period_ending'
            when period_ending < date '2012-01-01'
              or period_ending > date '2017-01-31'
                then 'period_out_of_range'
            when fiscal_year is null
                then 'null_source_year'
            when fiscal_year not between 2012 and 2017
                then 'invalid_source_year'
        end as dq_issue
    from renamed
)

select
    *,
    -- Only rows whose period cannot be trusted are unusable. A null or invalid source
    -- year does not matter, because fiscal_year_clean comes from period_ending.
    (dq_issue is null
     or dq_issue in ('null_source_year', 'invalid_source_year')) as is_usable
from classified
