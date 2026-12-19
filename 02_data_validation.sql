-- Olist E-commerce Analytics
-- Data-quality and relational-integrity checks
-- Run after all nine source tables have been loaded.

-- 1. Row counts by source table and combined import count.
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL SELECT 'ALL_TABLES',
    (SELECT COUNT(*) FROM customers)
  + (SELECT COUNT(*) FROM geolocation)
  + (SELECT COUNT(*) FROM sellers)
  + (SELECT COUNT(*) FROM product_category_name_translation)
  + (SELECT COUNT(*) FROM products)
  + (SELECT COUNT(*) FROM orders)
  + (SELECT COUNT(*) FROM order_items)
  + (SELECT COUNT(*) FROM order_payments)
  + (SELECT COUNT(*) FROM order_reviews);

-- 2. Duplicate checks for primary and composite keys.
-- Each query should return zero rows.
SELECT customer_id, COUNT(*) AS duplicate_count
FROM customers GROUP BY customer_id HAVING COUNT(*) > 1;

SELECT seller_id, COUNT(*) AS duplicate_count
FROM sellers GROUP BY seller_id HAVING COUNT(*) > 1;

SELECT product_id, COUNT(*) AS duplicate_count
FROM products GROUP BY product_id HAVING COUNT(*) > 1;

SELECT order_id, COUNT(*) AS duplicate_count
FROM orders GROUP BY order_id HAVING COUNT(*) > 1;

SELECT order_id, order_item_id, COUNT(*) AS duplicate_count
FROM order_items GROUP BY order_id, order_item_id HAVING COUNT(*) > 1;

SELECT order_id, payment_sequential, COUNT(*) AS duplicate_count
FROM order_payments GROUP BY order_id, payment_sequential HAVING COUNT(*) > 1;

SELECT review_id, order_id, COUNT(*) AS duplicate_count
FROM order_reviews GROUP BY review_id, order_id HAVING COUNT(*) > 1;

-- 3. Foreign-key checks.
-- Each relationship should return zero unmatched rows.
SELECT 'orders -> customers' AS relationship, COUNT(*) AS unmatched_rows
FROM orders o LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'order_items -> orders', COUNT(*)
FROM order_items oi LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_items -> products', COUNT(*)
FROM order_items oi LEFT JOIN products p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'order_items -> sellers', COUNT(*)
FROM order_items oi LEFT JOIN sellers s ON oi.seller_id = s.seller_id
WHERE s.seller_id IS NULL
UNION ALL
SELECT 'order_payments -> orders', COUNT(*)
FROM order_payments op LEFT JOIN orders o ON op.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_reviews -> orders', COUNT(*)
FROM order_reviews r LEFT JOIN orders o ON r.order_id = o.order_id
WHERE o.order_id IS NULL;

-- 4. Product-category mapping completeness.
-- Expected source-level checks from this project: two untranslated category
-- values and 610 product records with a genuinely NULL category.
SELECT
    COUNT(DISTINCT p.product_category_name) AS untranslated_category_values
FROM products p
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;

SELECT
    COUNT(*) AS products_with_null_category
FROM products
WHERE product_category_name IS NULL;

-- Identify the untranslated category values retained from the source.
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL
ORDER BY p.product_category_name;

-- 5. Dataset timestamp coverage.
SELECT
    MIN(order_purchase_timestamp) AS earliest_purchase,
    MAX(order_purchase_timestamp) AS latest_purchase
FROM orders;
