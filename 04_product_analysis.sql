-- Olist E-commerce Analytics
-- Product and category analysis
-- Item records are counted with COUNT(*); this is not the quantity field.
-- Item sales value sums order_items.price and excludes freight.

-- 1. Product-level sales value, item records, and average selling price.
SELECT
    oi.product_id,
    SUM(oi.price) AS item_sales_value,
    COUNT(*) AS item_records,
    SUM(oi.price) / NULLIF(COUNT(*), 0) AS average_selling_price
FROM order_items oi
GROUP BY oi.product_id
ORDER BY item_sales_value DESC;

-- 2. Category-level sales value, item records, and ASP.
-- Grouping by English label alone preserves the source query's NULL-label
-- limitation: genuinely NULL and untranslated categories share one NULL group.
SELECT
    t.product_category_name_english AS category,
    SUM(oi.price) AS item_sales_value,
    COUNT(*) AS item_records,
    SUM(oi.price) / NULLIF(COUNT(*), 0) AS average_selling_price
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
GROUP BY t.product_category_name_english
ORDER BY item_sales_value DESC;

-- 3. Category contribution using the English-label grouping above.
WITH category_sales AS (
    SELECT
        t.product_category_name_english AS category,
        SUM(oi.price) AS item_sales_value
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t
        ON p.product_category_name = t.product_category_name
    GROUP BY t.product_category_name_english
),
total_sales AS (
    SELECT SUM(price) AS total_item_sales_value
    FROM order_items
)
SELECT
    cs.category,
    cs.item_sales_value,
    cs.item_sales_value / NULLIF(ts.total_item_sales_value, 0) * 100 AS contribution_pct
FROM category_sales cs
CROSS JOIN total_sales ts
ORDER BY cs.item_sales_value DESC;

-- 4. Optional diagnostic: split the NULL English-label group into the
-- genuinely NULL source category and source labels missing translation.
SELECT
    CASE
        WHEN p.product_category_name IS NULL THEN 'Genuinely NULL source category'
        WHEN t.product_category_name_english IS NULL THEN 'Untranslated source category'
        ELSE 'Translated category'
    END AS category_mapping_status,
    COUNT(*) AS item_records,
    SUM(oi.price) AS item_sales_value
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
GROUP BY 1
ORDER BY item_sales_value DESC;
