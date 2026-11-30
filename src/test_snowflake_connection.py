import os

import snowflake.connector
from dotenv import load_dotenv


load_dotenv()


conn = snowflake.connector.connect(
    account=os.getenv("SNOWFLAKE_ACCOUNT"),
    user=os.getenv("SNOWFLAKE_USER"),
    password=os.getenv("SNOWFLAKE_PASSWORD"),
    role=os.getenv("SNOWFLAKE_ROLE"),
    warehouse=os.getenv("SNOWFLAKE_WAREHOUSE"),
    database=os.getenv("SNOWFLAKE_DATABASE"),
    schema=os.getenv("SNOWFLAKE_SCHEMA"),
)

cursor = conn.cursor()

try:
    cursor.execute(
        """
        SELECT
            CURRENT_VERSION(),
            CURRENT_USER(),
            CURRENT_ROLE(),
            CURRENT_DATABASE(),
            CURRENT_SCHEMA(),
            CURRENT_WAREHOUSE()
        """
    )

    result = cursor.fetchone()

    print("Snowflake connection successful:")
    print(f"Version:     {result[0]}")
    print(f"User:        {result[1]}")
    print(f"Role:        {result[2]}")
    print(f"Database:    {result[3]}")
    print(f"Schema:      {result[4]}")
    print(f"Warehouse:   {result[5]}")

finally:
    cursor.close()
    conn.close()