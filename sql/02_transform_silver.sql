USE WAREHOUSE RETAIL_WH;

USE DATABASE RETAIL_DW;

CREATE SCHEMA IF NOT EXISTS SILVER;

USE SCHEMA SILVER;

CREATE OR REPLACE TABLE SILVER.ORDERS AS
WITH ranked_orders AS (
    SELECT
        order_id,
        customer_id,
        order_status,

        TRY_TO_TIMESTAMP_NTZ(order_purchase_timestamp)
            AS order_purchase_at,

        TRY_TO_TIMESTAMP_NTZ(order_approved_at)
            AS order_approved_at,

        TRY_TO_TIMESTAMP_NTZ(order_delivered_carrier_date)
            AS order_delivered_carrier_at,

        TRY_TO_TIMESTAMP_NTZ(order_delivered_customer_date)
            AS order_delivered_customer_at,

        TRY_TO_TIMESTAMP_NTZ(order_estimated_delivery_date)
            AS order_estimated_delivery_at,

        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY order_purchase_timestamp
        ) AS rn

    FROM RETAIL_DW.BRONZE.RAW_ORDERS
)

SELECT
    order_id,
    customer_id,
    COALESCE(order_status, 'unknown') AS order_status,
    order_purchase_at,
    order_approved_at,
    order_delivered_carrier_at,
    order_delivered_customer_at,
    order_estimated_delivery_at

FROM ranked_orders

WHERE rn = 1;

CREATE OR REPLACE TABLE SILVER.CUSTOMERS AS
SELECT DISTINCT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state

FROM RETAIL_DW.BRONZE.RAW_CUSTOMERS;

CREATE OR REPLACE TABLE SILVER.PRODUCTS AS
SELECT
    product_id,
    product_category_name,

    TRY_TO_NUMBER(product_name_lenght)
        AS product_name_length,

    TRY_TO_NUMBER(product_description_lenght)
        AS product_description_length,

    TRY_TO_NUMBER(product_photos_qty)
        AS product_photos_qty,

    TRY_TO_NUMBER(product_weight_g)
        AS product_weight_g,

    TRY_TO_NUMBER(product_length_cm)
        AS product_length_cm,

    TRY_TO_NUMBER(product_height_cm)
        AS product_height_cm,

    TRY_TO_NUMBER(product_width_cm)
        AS product_width_cm

FROM RETAIL_DW.BRONZE.RAW_PRODUCTS;

CREATE OR REPLACE TABLE SILVER.SELLERS AS
SELECT DISTINCT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state

FROM RETAIL_DW.BRONZE.RAW_SELLERS;

CREATE OR REPLACE TABLE SILVER.ORDER_PAYMENTS AS
SELECT
    order_id,

    TRY_TO_NUMBER(payment_sequential)
        AS payment_sequential,

    COALESCE(payment_type, 'unknown')
        AS payment_type,

    TRY_TO_NUMBER(payment_installments)
        AS payment_installments,

    TRY_TO_DECIMAL(payment_value::VARCHAR, 12, 2)
        AS payment_value

FROM RETAIL_DW.BRONZE.RAW_ORDER_PAYMENTS;

CREATE OR REPLACE TABLE SILVER.ORDER_REVIEWS AS
SELECT
    review_id,
    order_id,

    TRY_TO_NUMBER(review_score)
        AS review_score,

    review_comment_title,
    review_comment_message,

    TRY_TO_TIMESTAMP_NTZ(review_creation_date)
        AS review_created_at,

    TRY_TO_TIMESTAMP_NTZ(review_answer_timestamp)
        AS review_answered_at

FROM RETAIL_DW.BRONZE.RAW_ORDER_REVIEWS;

CREATE OR REPLACE TABLE SILVER.GEOLOCATION AS
SELECT DISTINCT
    geolocation_zip_code_prefix,
    geolocation_lat,
    geolocation_lng,
    geolocation_city,
    geolocation_state

FROM RETAIL_DW.BRONZE.RAW_GEOLOCATION;

CREATE OR REPLACE TABLE SILVER.PRODUCT_CATEGORY_TRANSLATION AS
SELECT
    product_category_name,
    product_category_name_english

FROM RETAIL_DW.BRONZE.RAW_PRODUCT_CATEGORY_TRANSLATION;

-- ==========================================
-- DATA QUALITY CHECKS
-- ==========================================

-- Check 1 — order_id không được NULL
SELECT COUNT(*) AS null_order_ids
FROM SILVER.ORDERS
WHERE order_id IS NULL;

-- Check 2 — order_id không bị duplicate
SELECT
    order_id,
    COUNT(*) AS duplicate_count
FROM SILVER.ORDERS
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Check 3 — customer_id không NULL
SELECT COUNT(*) AS null_customer_ids
FROM SILVER.ORDERS
WHERE customer_id IS NULL;

-- Check 4 — customer_id không bị duplicate
SELECT
    customer_id,
    COUNT(*) AS duplicate_count             
FROM SILVER.CUSTOMERS
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- ==========================================
-- DATA QUALITY CHECKS
-- ==========================================

-- Check 1 — order_id không được NULL
SELECT COUNT(*) AS null_order_ids
FROM SILVER.ORDERS
WHERE order_id IS NULL;


-- Check 2 — order_id không bị duplicate
SELECT
    order_id,
    COUNT(*) AS duplicate_count
FROM SILVER.ORDERS
GROUP BY order_id
HAVING COUNT(*) > 1;


-- Check 3 — customer_id không NULL
SELECT COUNT(*) AS null_customer_ids
FROM SILVER.ORDERS
WHERE customer_id IS NULL;


-- Check 4 — customer_id không bị duplicate trong bảng CUSTOMERS
SELECT
    customer_id,
    COUNT(*) AS duplicate_count
FROM SILVER.CUSTOMERS
GROUP BY customer_id
HAVING COUNT(*) > 1;


-- Check 5 — price không được âm
SELECT COUNT(*) AS negative_prices
FROM SILVER.ORDER_ITEMS
WHERE price < 0;


-- Check 6 — freight_value không được âm
SELECT COUNT(*) AS negative_freight_values
FROM SILVER.ORDER_ITEMS
WHERE freight_value < 0;


-- Check 7 — review_score phải nằm trong khoảng 1–5
SELECT COUNT(*) AS invalid_review_scores
FROM SILVER.ORDER_REVIEWS
WHERE review_score IS NOT NULL
  AND (review_score < 1 OR review_score > 5);


-- Check 8 — ORDER_ITEMS phải tham chiếu đến order tồn tại
SELECT COUNT(*) AS orphan_order_items
FROM SILVER.ORDER_ITEMS oi
LEFT JOIN SILVER.ORDERS o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;



