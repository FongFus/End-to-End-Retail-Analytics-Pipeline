Dưới đây là toàn bộ nội dung file **`README.md`** đã được bọc gọn trong khối code block để bạn bấm nút **Copy** một lần là xong, đồng thời giữ nguyên cả 2 file `03_model_gold.sql` và `model_gold.sql` theo đúng cấu trúc thư mục thực tế của bạn:

```markdown
# End-to-End Retail Analytics Pipeline (Snowflake + Python + Power BI)

An end-to-end Data Engineering and Business Intelligence solution built on **Snowflake** using the **Medallion Architecture (`BRONZE` → `SILVER` → `GOLD`)**, automated **Python** ingestion, **Star Schema** dimensional modeling, and interactive **Power BI** reporting with built-in **Data Reconciliation**.

---

## 1. System Architecture & Data Flow

```mermaid
flowchart LR
    A[Raw CSV Files<br/>Olist E-Commerce Dataset] -->|Python & Pandas<br/>write_pandas| B[(Snowflake<br/>BRONZE Schema)]
    B -->|SQL Cleansing &<br/>SP_LOAD_SILVER| C[(Snowflake<br/>SILVER Schema)]
    C -->|Dimensional Modeling<br/>Star Schema| D[(Snowflake<br/>GOLD Schema)]
    C -.->|Grain-Level Audit<br/>Row & Financial Check| E[GOLD.AUDIT_RECONCILIATION]
    D -->|Import Mode| F[Power BI Desktop<br/>Star Schema & DAX]
    E -->|Import Mode| F
```

### Key Engineering Highlights
* **Automated Python Ingestion:** Built `src/ingest_bronze.py` leveraging `snowflake-connector-python` and `write_pandas()` to load raw Kaggle CSV files directly into Snowflake `BRONZE` tables without manual UI uploads.
* **Data Quality & Cleansing (`SILVER`):** Implemented deduplication (`ROW_NUMBER()`), null handling (`COALESCE`), timestamp standardization, and automated data quality checks encapsulated inside a Snowflake Stored Procedure (`SP_LOAD_SILVER()`).
* **Dimensional Modeling (`GOLD`):** Designed a clean **Star Schema** centered around `FACT_SALES` (grain: *1 order line item*) connected via 1-to-Many relationships to `DIM_CUSTOMERS`, `DIM_PRODUCTS`, and `DIM_DATE`.
* **Grain-Aligned Data Reconciliation:** Added automated audit checks comparing `SILVER.ORDER_ITEMS` against `GOLD.FACT_SALES` across row counts, product revenue, and freight charges (`variance = 0`) to guarantee zero data loss or fan-out during joins.

---

## 2. Power BI Dashboard Showcase

### Page 1: Executive Overview
*Tracks core business KPIs (Total Revenue, Total Orders, Average Order Value, MoM Growth %), monthly revenue trends (`YYYY-MM`), Top 10 Product Categories, and regional revenue performance by state.*

![Executive Overview](doc/images/page1_executive.png)

---

### Page 2: Operations & Data Reconciliation
*Monitors logistics efficiency (Average Delivery Days by Customer State, Total Freight) alongside the automated Silver-to-Gold Data Reconciliation audit table.*

![Operations & Reconciliation](doc/images/page2_operations.png)

---

### Star Schema Data Model
*1-to-Many relationships connecting conformed dimensions to `FACT_SALES`, with a dedicated `_Measures` table for DAX calculations and a standalone `AUDIT_RECONCILIATION` table.*

![Star Schema](doc/images/star_schema.png)

---

## 3. Repository Structure

```text
End-to-End-Retail-Analytics-Pipeline/
├── data raw/                        # Local raw CSV files (ignored in Git)
├── doc/
│   ├── images/                      # Dashboard and Star Schema screenshots
│   │   ├── page1_executive.png
│   │   ├── page2_operations.png
│   │   └── star_schema.png
│   ├── data_dictionary.md           # Detailed schema & column 
│   └── data_dictionary_eng.md           
documentation for Gold layer
├── powerbi/
│   └── Retail_Analytics_Dashboard.pbix
├── sql/
│   ├── 00_setup.sql                 # Database, Schemas (BRONZE/SILVER/GOLD) & Warehouse setup
│   ├── 01_bronze_ingestion.sql      # DDL definitions for raw Bronze tables
│   ├── 02_transform_silver.sql      # Cleansing logic, DQ checks & SP_LOAD_SILVER()
│   ├── 03_model_gold.sql            # Star Schema DDL/DML for Gold layer
│   └── model_gold.sql               # Gold layer analytical views & audit reconciliation logic
├── src/
│   ├── ingest_bronze.py             # Automated Python ingestion script using write_pandas()
│   └── test_snowflake_connection.py # Connectivity & credential verification script
├── .env                             # Environment variables (excluded via .gitignore)
├── .gitignore
├── README.md
└── requirements.txt
```

*(For full table and column specifications, see the [Data Dictionary](doc/data_dictionary_eng.md)).*

---

## 4. Pipeline Runbook (How to Reproduce)

### Prerequisites
* Snowflake account (Trial or Enterprise) with `SYSADMIN` / `ACCOUNTADMIN` privileges.
* Python 3.9+ installed locally.
* Power BI Desktop (Windows).
* Dataset: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) placed inside the `data raw/` folder.

### Step 1: Clone Repository & Configure Environment
1. Clone the repository and navigate to the project root:
   ```bash
   git clone [https://github.com/](https://github.com/)<your-username>/End-to-End-Retail-Analytics-Pipeline.git
   cd End-to-End-Retail-Analytics-Pipeline
   ```
2. Create and activate a virtual environment, then install dependencies:
   ```bash
   python -m venv .venv
   # Windows:
   .venv\Scripts\activate
   # macOS/Linux:
   source .venv/bin/activate

   pip install -r requirements.txt
   ```
3. Create a `.env` file in the root directory with your Snowflake credentials:
   ```env
   SNOWFLAKE_ACCOUNT=<your_account_identifier>
   SNOWFLAKE_USER=<your_username>
   SNOWFLAKE_PASSWORD=<your_password>
   SNOWFLAKE_WAREHOUSE=<your_warehouse>
   SNOWFLAKE_DATABASE=RETAIL_DW
   ```
4. Verify connectivity:
   ```bash
   python src/test_snowflake_connection.py
   ```

### Step 2: Provision Snowflake Infrastructure & Ingest Raw Data (`BRONZE`)
1. Execute `sql/00_setup.sql` and `sql/01_bronze_ingestion.sql` in Snowsight (or via VS Code Snowflake extension) to initialize `RETAIL_DW`, schemas, and target Bronze tables.
2. Run the Python ingestion pipeline to load CSV files into `RETAIL_DW.BRONZE`:
   ```bash
   python src/ingest_bronze.py
   ```

### Step 3: Transform & Model Data (`SILVER` → `GOLD`)
1. Execute `sql/02_transform_silver.sql` and invoke the stored procedure to cleanse and validate data:
   ```sql
   CALL RETAIL_DW.SILVER.SP_LOAD_SILVER();
   ```
2. Execute `sql/03_model_gold.sql` and `sql/model_gold.sql` to populate `DIM_CUSTOMERS`, `DIM_PRODUCTS`, `DIM_DATE`, `FACT_SALES`, and refresh `GOLD.AUDIT_RECONCILIATION`.
3. Confirm that all reconciliation checks return `VARIANCE = 0` and `STATUS = 'PASS'`.

### Step 4: Refresh Power BI Report
1. Open `powerbi/Retail_Analytics_Dashboard.pbix` in Power BI Desktop.
2. Click **Home → Refresh**, enter your Snowflake credentials when prompted, and verify that all visuals and reconciliation metrics update cleanly.

```