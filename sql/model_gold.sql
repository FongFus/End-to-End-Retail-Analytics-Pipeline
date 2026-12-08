CREATE OR REPLACE TABLE RETAIL_DW.GOLD.AUDIT_RECONCILIATION AS
WITH silver_metrics AS (
    SELECT 
        COUNT(*) AS silver_row_count,
        ROUND(SUM(price), 2) AS silver_total_revenue,
        ROUND(SUM(freight_value), 2) AS silver_total_freight
    FROM RETAIL_DW.SILVER.ORDER_ITEMS
    -- Nếu ở GOLD.FACT_SALES bạn có lọc trạng thái đơn (vd: order_status = 'delivered'), 
    -- hãy JOIN với SILVER.ORDERS và thêm điều kiện WHERE tương tự tại đây để 2 bên khớp grain 100%!
),
gold_metrics AS (
    SELECT 
        COUNT(*) AS gold_row_count,
        ROUND(SUM(sales_amount), 2) AS gold_total_revenue,
        ROUND(SUM(freight_amount), 2) AS gold_total_freight
    FROM RETAIL_DW.GOLD.FACT_SALES
)
-- Kiểm tra 1: Đối soát số lượng bản ghi (Grain Check: 1 row = 1 order item)
SELECT 
    'Order Items Row Count (Grain Check)' AS check_name,
    'SILVER.ORDER_ITEMS' AS source_table,
    'GOLD.FACT_SALES' AS target_table,
    s.silver_row_count AS source_value,
    g.gold_row_count AS target_value,
    (s.silver_row_count - g.gold_row_count) AS variance,
    CASE WHEN s.silver_row_count = g.gold_row_count THEN 'PASS' ELSE 'FAIL' END AS status,
    CURRENT_TIMESTAMP() AS checked_at
FROM silver_metrics s CROSS JOIN gold_metrics g

UNION ALL

-- Kiểm tra 2: Đối soát tổng doanh thu sản phẩm (Financial Check)
SELECT 
    'Total Product Revenue ($)' AS check_name,
    'SILVER.ORDER_ITEMS' AS source_table,
    'GOLD.FACT_SALES' AS target_table,
    s.silver_total_revenue AS source_value,
    g.gold_total_revenue AS target_value,
    ROUND(s.silver_total_revenue - g.gold_total_revenue, 2) AS variance,
    CASE WHEN s.silver_total_revenue = g.gold_total_revenue THEN 'PASS' ELSE 'FAIL' END AS status,
    CURRENT_TIMESTAMP() AS checked_at
FROM silver_metrics s CROSS JOIN gold_metrics g

UNION ALL

-- Kiểm tra 3: Đối soát tổng phí vận chuyển (Freight Check)
SELECT 
    'Total Freight Amount ($)' AS check_name,
    'SILVER.ORDER_ITEMS' AS source_table,
    'GOLD.FACT_SALES' AS target_table,
    s.silver_total_freight AS source_value,
    g.gold_total_freight AS target_value,
    ROUND(s.silver_total_freight - g.gold_total_freight, 2) AS variance,
    CASE WHEN s.silver_total_freight = g.gold_total_freight THEN 'PASS' ELSE 'FAIL' END AS status,
    CURRENT_TIMESTAMP() AS checked_at
FROM silver_metrics s CROSS JOIN gold_metrics g;