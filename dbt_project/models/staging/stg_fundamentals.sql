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
)

select * from renamed
