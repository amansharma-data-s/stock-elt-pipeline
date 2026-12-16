import os
import pandas as pd
from dotenv import load_dotenv
from google.cloud import bigquery

# Load GCP_PROJECT_ID and GOOGLE_APPLICATION_CREDENTIALS 
# from config/.env
load_dotenv("config/.env")

PROJECT_ID = os.getenv("GCP_PROJECT_ID")
DATASET_ID =("raw")

client = bigquery.Client(project = PROJECT_ID)

def ensure_dataset_exist():
    dataset_ref =f"{PROJECT_ID}.{DATASET_ID}"
    try:
        client.get_dataset(dataset_ref)
        print(f"Dataset {dataset_ref}already exists.")
    except Exception:
        dataset = bigquery.Dataset(dataset_ref)
        dataset.location ="US"
        client.create_dataset(dataset)
        print(f"created dataset {dataset_ref}.")


def clean_column_names(df):
    # BigQuery column names can't contain spaces or most special characters
    df.columns = (
        df.columns
        .str.strip()
        .str.replace(r"[^0-9a-zA-Z_]+", "_", regex=True)
    )
    return df

def load_csv_to_bq(csv_path, table_name):
    df = pd.read_csv(csv_path)
    df = clean_column_names(df)

    table_ref = f"{PROJECT_ID}.{DATASET_ID}.{table_name}"

    job_config = bigquery.Load.Job.Config(
        write_disposition = "WRITE_TRUNCATE",
        autodetect=True,
    )

    job = client.load_table_from_dataframe(df, table_ref,job_config = job_config)
    job.result()

    print(f"Loaded {len(df)} rows into {table_ref}")

if __name__ == "__main__":
    ensure_dataset_exist()

   
    load_csv_to_bq("data/prices-split-adjusted.csv", "prices")
    load_csv_to_bq("data/fundamentals.csv", "fundamentals")
    load_csv_to_bq("data/securities.csv", "securities")

    print("Bulk load complete")