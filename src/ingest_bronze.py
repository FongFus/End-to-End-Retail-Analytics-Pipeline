import os
from pathlib import Path

import pandas as pd
import snowflake.connector
from dotenv import load_dotenv
from snowflake.connector.pandas_tools import write_pandas


# Load environment variables
load_dotenv()


# Project paths
BASE_DIR = Path(__file__).resolve().parents[1]
RAW_DATA_DIR = BASE_DIR / "data" / "raw"


# Snowflake connection
conn = snowflake.connector.connect(
    account=os.getenv("SNOWFLAKE_ACCOUNT"),
    user=os.getenv("SNOWFLAKE_USER"),
    password=os.getenv("SNOWFLAKE_PASSWORD"),
    role=os.getenv("SNOWFLAKE_ROLE"),
    warehouse=os.getenv("SNOWFLAKE_WAREHOUSE"),
    database=os.getenv("SNOWFLAKE_DATABASE"),
    schema=os.getenv("SNOWFLAKE_SCHEMA"),
)


# CSV -> Snowflake table mapping
TABLE_MAPPING = {
    "olist_orders_dataset.csv": "RAW_ORDERS",
    "olist_order_items_dataset.csv": "RAW_ORDER_ITEMS",
    "olist_customers_dataset.csv": "RAW_CUSTOMERS",
    "olist_products_dataset.csv": "RAW_PRODUCTS",
    "olist_sellers_dataset.csv": "RAW_SELLERS",
    "olist_order_payments_dataset.csv": "RAW_ORDER_PAYMENTS",
    "olist_order_reviews_dataset.csv": "RAW_ORDER_REVIEWS",
    "olist_geolocation_dataset.csv": "RAW_GEOLOCATION",
    "product_category_name_translation.csv": "RAW_PRODUCT_CATEGORY_TRANSLATION",
}


def ingest_csv(file_name: str, table_name: str) -> None:
    file_path = RAW_DATA_DIR / file_name

    print(f"\nReading: {file_name}")

    df = pd.read_csv(file_path)

    print(f"Rows: {len(df):,}")
    print(f"Columns: {len(df.columns)}")

    success, nchunks, nrows, output = write_pandas(
        conn=conn,
        df=df,
        table_name=table_name,
        database="RETAIL_DW",
        schema="BRONZE",
        auto_create_table=True,
        overwrite=True,
    )

    if success:
        print(f"Loaded successfully -> BRONZE.{table_name}")
        print(f"Rows loaded: {nrows:,}")
    else:
        raise RuntimeError(
            f"Failed to load {file_name} into BRONZE.{table_name}"
        )


def main() -> None:
    print("Starting Bronze ingestion...")
    print(f"Raw data directory: {RAW_DATA_DIR}")

    for file_name, table_name in TABLE_MAPPING.items():
        ingest_csv(file_name, table_name)

    print("\nBronze ingestion completed successfully.")


if __name__ == "__main__":
    try:
        main()
    finally:
        conn.close()