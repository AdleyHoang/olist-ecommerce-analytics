-- Olist E-commerce Analytics
-- Business performance analysis
-- Item sales value = SUM(order_items.price); freight is excluded.
-- Queries include every order status unless explicitly filtered.

-- 1. Comparable-period performance: January-August 2017 vs January-August 2018.
WITH periods AS (
    SELECT 2017 AS order_year, DATE '2017-01-01' AS start_date, DATE '2017-09-01' AS end_date
    UNION ALL
    SELECT 2018, DATE '2018-01-01', DATE '2018-09-01'
)
SELECT
    p.order_year,
    COUNT(DISTINCT o.order_id) AS orders_in_orders_table,
    COUNT(DISTINCT oi.order_id) AS orders_with_item_records,
    SUM(oi.price) AS item_sales_value,
    SUM(oi.price) / NULLIF(COUNT(DISTINCT oi.order_id), 0) AS aov_on_item_linked_orders,
    COUNT(oi.order_id) AS item_records
FROM periods p
JOIN orders o
    ON o.order_purchase_timestamp >= p.start_date
   AND o.order_purchase_timestamp < p.end_date
LEFT JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY p.order_year
ORDER BY p.order_year;

-- 2. Monthly trend for comparable January-August windows in both years.
WITH comparable_orders AS (
    SELECT
        o.order_id,
        o.order_status,
        o.order_purchase_timestamp,
        oi.order_item_id,
        oi.price
    FROM orders o
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    WHERE
        (o.order_purchase_timestamp >= TIMESTAMP '2017-01-01'
         AND o.order_purchase_timestamp < TIMESTAMP '2017-09-01')
        OR
        (o.order_purchase_timestamp >= TIMESTAMP '2018-01-01'
         AND o.order_purchase_timestamp < TIMESTAMP '2018-09-01')
)
SELECT
    EXTRACT(YEAR FROM order_purchase_timestamp)::INT AS order_year,
    EXTRACT(MONTH FROM order_purchase_timestamp)::INT AS order_month,
    COUNT(DISTINCT order_id) AS orders_in_orders_table,
    COUNT(DISTINCT CASE WHEN order_item_id IS NOT NULL THEN order_id END) AS orders_with_item_records,
    SUM(price) AS item_sales_value,
    SUM(price) / NULLIF(COUNT(DISTINCT CASE WHEN order_item_id IS NOT NULL THEN order_id END), 0)
        AS aov_on_item_linked_orders,
    COUNT(order_item_id) AS item_records
FROM comparable_orders
GROUP BY order_year, order_month
ORDER BY order_year, order_month;

-- 3. Category composition with explicit treatment of NULL and untranslated labels.
WITH category_sales AS (
    SELECT
        CASE
            WHEN p.product_category_name IS NULL THEN 'Unknown Category'
            WHEN t.product_category_name_english IS NULL THEN p.product_category_name
            ELSE t.product_category_name_english
        END AS category,
        SUM(oi.price) AS item_sales_value
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t
        ON p.product_category_name = t.product_category_name
    GROUP BY 1
),
total_sales AS (
    SELECT SUM(price) AS total_item_sales_value
    FROM order_items
)
SELECT
    cs.category,
    cs.item_sales_value,
    cs.item_sales_value / NULLIF(ts.total_item_sales_value, 0) * 100 AS sales_value_share_pct
FROM category_sales cs
CROSS JOIN total_sales ts
ORDER BY cs.item_sales_value DESC;

-- 4. Sensitivity check restricted to delivered orders, same comparison windows.
WITH periods AS (
    SELECT 2017 AS order_year, TIMESTAMP '2017-01-01' AS start_ts, TIMESTAMP '2017-09-01' AS end_ts
    UNION ALL
    SELECT 2018, TIMESTAMP '2018-01-01', TIMESTAMP '2018-09-01'
)
SELECT
    p.order_year,
    COUNT(DISTINCT o.order_id) AS delivered_orders_with_item_records,
    SUM(oi.price) AS delivered_item_sales_value,
    SUM(oi.price) / NULLIF(COUNT(DISTINCT o.order_id), 0) AS delivered_aov
FROM periods p
JOIN orders o
    ON o.order_purchase_timestamp >= p.start_ts
   AND o.order_purchase_timestamp < p.end_ts
   AND o.order_status = 'delivered'
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY p.order_year
ORDER BY p.order_year;

-- Metric definitions:
-- * item_sales_value sums order_items.price and excludes freight_value.
-- * orders_in_orders_table counts all orders in the selected date window.
-- * orders_with_item_records counts distinct orders joined to order_items.
-- * AOV uses only orders with item records as its denominator.
-- * The primary analysis includes all order statuses; delivered-only results
--   are a separate sensitivity check, not a replacement for the main metric.
