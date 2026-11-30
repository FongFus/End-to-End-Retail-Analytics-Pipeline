-- 1. Setup --
USE WAREHOUSE RETAIL_WH;
USE DATABASE RETAIL_DW;

CREATE SCHEMA IF NOT EXISTS GOLD;

USE SCHEMA GOLD;

-- 2. GOLD.DIM_DATE --
CREATE OR REPLACE TABLE GOLD.DIM_DATE AS

WITH date_range AS (
    SELECT
        MIN(DATE(order_purchase_at)) AS min_date,
        MAX(DATE(order_purchase_at)) AS max_date
    FROM SILVER.ORDERS
),

dates AS (
    SELECT
        DATEADD(
            DAY,
            SEQ4(),
            min_date
        ) AS full_date
    FROM date_range,
         TABLE(GENERATOR(ROWCOUNT => 10000))
    WHERE DATEADD(
        DAY,
        SEQ4(),
        min_date
    ) <= max_date
)

SELECT
    TO_NUMBER(TO_CHAR(full_date, 'YYYYMMDD')) AS date_key,
    full_date,

    YEAR(full_date) AS year,

    QUARTER(full_date) AS quarter,

    MONTH(full_date) AS month,

    MONTHNAME(full_date) AS month_name,

    WEEKOFYEAR(full_date) AS week_of_year,

    DAY(full_date) AS day,

    DAYOFWEEK(full_date) AS day_of_week,

    DAYNAME(full_date) AS day_name,

    CASE
        WHEN DAYOFWEEK(full_date) IN (1, 7)
            THEN TRUE
        ELSE FALSE
    END AS is_weekend

FROM dates;

-- 3. GOLD.DIM_CUSTOMERS --
CREATE OR REPLACE TABLE GOLD.DIM_CUSTOMERS AS

SELECT
    ROW_NUMBER() OVER (
        ORDER BY customer_id
    ) AS customer_key,

    customer_id,

    customer_unique_id,

    customer_zip_code_prefix,

    customer_city,

    customer_state

FROM SILVER.CUSTOMERS;

-- 4. GOLD.DIM_PRODUCTS --
CREATE OR REPLACE TABLE GOLD.DIM_PRODUCTS AS

SELECT
    ROW_NUMBER() OVER (
        ORDER BY p.product_id
    ) AS product_key,

    p.product_id,

    COALESCE(
        p.product_category_name,
        'unknown'
    ) AS product_category_name,

    COALESCE(
        t.product_category_name_english,
        'unknown'
    ) AS product_category_name_english,

    p.product_name_length,

    p.product_description_length,

    p.product_photos_qty,

    p.product_weight_g,

    p.product_length_cm,

    p.product_height_cm,

    p.product_width_cm

FROM SILVER.PRODUCTS p

LEFT JOIN SILVER.PRODUCT_CATEGORY_TRANSLATION t
    ON p.product_category_name = t.product_category_name;

-- 5. GOLD.FACT_SALES --
CREATE OR REPLACE TABLE GOLD.FACT_SALES AS

SELECT
    -- Surrogate / foreign keys
    dc.customer_key,
    dp.product_key,
    dd.date_key,

    -- Degenerate/source identifiers
    oi.order_id,
    oi.order_item_id,
    oi.seller_id,

    -- Measures
    1 AS quantity,

    oi.price AS sales_amount,

    oi.freight_value AS freight_amount,

    oi.price + oi.freight_value
        AS total_order_item_value,

    -- Delivery metric
    CASE
        WHEN o.order_delivered_customer_at IS NOT NULL
         AND o.order_purchase_at IS NOT NULL
        THEN DATEDIFF(
            DAY,
            DATE(o.order_purchase_at),
            DATE(o.order_delivered_customer_at)
        )
        ELSE NULL
    END AS delivery_days

FROM SILVER.ORDER_ITEMS oi

INNER JOIN SILVER.ORDERS o
    ON oi.order_id = o.order_id

LEFT JOIN GOLD.DIM_CUSTOMERS dc
    ON o.customer_id = dc.customer_id

LEFT JOIN GOLD.DIM_PRODUCTS dp
    ON oi.product_id = dp.product_id

LEFT JOIN GOLD.DIM_DATE dd
    ON DATE(o.order_purchase_at) = dd.full_date;

