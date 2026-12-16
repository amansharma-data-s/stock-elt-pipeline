import os
import time
import pandas as pd
import requests
from dotenv import load_dotenv
from google.cloud import bigquery 

load_dotenv("config/.env")

PROJECT_ID = os.getenv("GCP_PROJECT_ID")
API_KEY = os.getenv("ALPHAVANTAGE_API_KEY")
DATASET_ID = "raw"
TABLE_ID ="api_prices"

client = bigquery.Client(project = PROJECT_ID)


# Hardcoded watchlist — kept small on purpose. Alpha Vantage's free tier
# allows only 25 requests/day total, and this script uses 1 request per
# ticker per run, so the list length directly sets the daily request budget.

WATCHLIST_TICKERS = ["AAPL", "MSFT", "AMZN", "GOOGL", "JPM"]


def get_quote(symbol):
    url = "https://www.alphavantage.co/query"
    params = {
        "function" : "GLOBAL_QUOTE",
        "symbol": symbol,
        "apikey": API_KEY,
    }
    response = requests.get(url, params=params)
    data = response.json()

    quote = data.get("Global Quote")
    if not quote or "05. price" not in quote:
        print(F"NO data returned for {symbol}: {data}")
        return None

    return{
        "ticker": quote.get("01. symbol"),
        "trading_date": quote.get("07. latest trading day"),
        "open": float(quote.get("02. open", 0)),
        "high": float(quote.get("03. high", 0)),
        "low": float(quote.get("04. low", 0)),
        "close": float(quote.get("05. price", 0)),
        "volume": int(quote.get("06. volume", 0)),
        "previous_close": float(quote.get("08. previous close", 0)),
        "change": float(quote.get("09. change", 0)),
        "change_percent": quote.get("10. change percent"),
   
    }


def fetch_all_quotes():
    rows = []
    for ticker in WATCHLIST_TICKERS:
        print(f"Fetching {ticker}...")
        quote = get_quote(ticker)
        if quote:
            rows.append(quote)
        time.sleep(1)
    return pd.DataFrame(rows)

def append_to_bigquery(df):
    if df.empty:
        print("No rows to load — skipping BigQuery load.")
        return

    table_ref = f"{PROJECT_ID}.{DATASET_ID}.{TABLE_ID}"

    job_config = bigquery.LoadJobConfig(
        write_disposition="WRITE_APPEND",
        autodetect=True,
    )

    job = client.load_table_from_dataframe(df, table_ref, job_config=job_config)
    job.result()

    print(f"Appended {len(df)} rows into {table_ref}")


if __name__ == "__main__":
    df = fetch_all_quotes()
    print(df)
    if df.empty:
        raise SystemExit("No quotes fetched from Alpha Vantage, failing so the pipeline can retry.")
    append_to_bigquery(df)