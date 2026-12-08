# Data Dictionary — Gold Layer (`RETAIL_DW.GOLD`)

This document defines the schema, grain, keys, and business logic of the **Star Schema** tables and the **Data Reconciliation** audit table inside the `RETAIL_DW.GOLD` schema, serving as the semantic foundation for Power BI reporting.

---

## 1. `GOLD.FACT_SALES`
* **Description:** Central fact table storing line-item transactional metrics for retail sales and delivery performance.
* **Grain:** 1 row = 1 order item (`order_item_id`) within an order (`order_id`).

| Column Name | Data Type | Key Type | Business Description |
| :--- | :--- | :--- | :--- |
| `sales_key` | VARCHAR / NUMBER | Primary Key (PK) | Unique surrogate identifier for each order line item. |
| `order_id` | VARCHAR | Degenerate Dim | Original order identifier used to calculate distinct order counts (`Total Orders`). |
| `customer_key` | VARCHAR | Foreign Key (FK) | References `GOLD.DIM_CUSTOMERS(customer_key)`. |
| `product_key` | VARCHAR | Foreign Key (FK) | References `GOLD.DIM_PRODUCTS(product_key)`. |
| `date_key` | DATE / NUMBER | Foreign Key (FK) | References `GOLD.DIM_DATE(date_key)` based on order purchase date. |
| `sales_amount` | NUMBER(10,2) | Metric | Net product price (excluding shipping/freight charges). |
| `freight_amount` | NUMBER(10,2) | Metric | Shipping cost allocated to the specific order item. |
| `total_order_item_value` | NUMBER(10,2) | Metric | Gross amount paid by the customer (`sales_amount + freight_amount`). |
| `delivery_days` | NUMBER(10,2) | Metric | Actual transit duration in days from order purchase timestamp to customer delivery. |

---

## 2. `GOLD.DIM_CUSTOMERS`
* **Description:** Customer dimension table containing unique customer identifiers and geographic attributes.
* **Grain:** 1 row = 1 unique customer record.

| Column Name | Data Type | Key Type | Business Description |
| :--- | :--- | :--- | :--- |
| `customer_key` | VARCHAR | Primary Key (PK) | Surrogate/natural primary key identifying the customer in the Star Schema. |
| `customer_unique_id` | VARCHAR | Attribute | Persistent unique identifier assigned to an individual customer across multiple orders. |
| `customer_city` | VARCHAR | Attribute | Standardized city name of the customer's shipping address. |
| `customer_state` | VARCHAR | Attribute | Two-letter Brazilian state code (e.g., `SP`, `RJ`, `MG`). |

---

## 3. `GOLD.DIM_PRODUCTS`
* **Description:** Product dimension table containing standardized product categories and physical specifications.
* **Grain:** 1 row = 1 unique product (`product_id`).

| Column Name | Data Type | Key Type | Business Description |
| :--- | :--- | :--- | :--- |
| `product_key` | VARCHAR | Primary Key (PK) | Unique identifier for each product SKU. |
| `product_category_name_english` | VARCHAR | Attribute | Product category name translated and standardized into English. |
| `product_weight_g` | NUMBER | Attribute | Product weight measured in grams. |

---

## 4. `GOLD.DIM_DATE`
* **Description:** Conformed calendar dimension supporting time-series trending and DAX Time Intelligence (`DATEADD`, MoM growth).
* **Grain:** 1 row = 1 calendar day.

| Column Name | Data Type | Key Type | Business Description |
| :--- | :--- | :--- | :--- |
| `date_key` | DATE / NUMBER | Primary Key (PK) | Primary calendar key (`YYYY-MM-DD` or `YYYYMMDD`). |
| `full_date` | DATE | Attribute | Full calendar date value. |
| `year` | NUMBER | Attribute | Calendar year (e.g., `2017`, `2018`). |
| `quarter` | NUMBER | Attribute | Calendar quarter (`1` to `4`). |
| `month` | NUMBER | Attribute | Numeric month of the year (`1` to `12`). |
| `year_month` | VARCHAR | Attribute | Formatted `YYYY-MM` string used for chronological sorting on X-axis visuals. |

---

## 5. `GOLD.AUDIT_RECONCILIATION`
* **Description:** Automated pipeline audit table validating data completeness and financial accuracy between the `SILVER` and `GOLD` layers at a matching grain.

| Column Name | Data Type | Business Description |
| :--- | :--- | :--- |
| `check_name` | VARCHAR | Name of the reconciliation rule (e.g., Row Count Grain Check, Total Product Revenue, Total Freight). |
| `source_table` | VARCHAR | Upstream table being audited (`SILVER.ORDER_ITEMS`). |
| `target_table` | VARCHAR | Downstream dimensional fact table (`GOLD.FACT_SALES`). |
| `source_value` | NUMBER | Aggregated count or financial sum measured in the `SILVER` layer. |
| `target_value` | NUMBER | Aggregated count or financial sum measured in the `GOLD` layer. |
| `variance` | NUMBER | Calculated discrepancy (`source_value - target_value`). Expected value is `0`. |
| `status` | VARCHAR | Audit result flag (`PASS` if `variance = 0`, otherwise `FAIL`). |
| `checked_at` | TIMESTAMP | Execution timestamp of the reconciliation audit. |