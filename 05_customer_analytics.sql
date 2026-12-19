-- Olist E-commerce Analytics
-- Customer profile, purchasing behavior, monetary value, and RFM segmentation
-- Customer identity is based on customer_unique_id.
-- Unless stated otherwise, all order statuses are included.

-- 1. Customer profile: customer records vs unique customers.
SELECT
    COUNT(DISTINCT customer_id) AS customer_records,
    COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM customers;

-- 2. Customer distribution by state.
-- Counts are customer-state combinations, not mutually exclusive customers.
SELECT
    customer_state,
    COUNT(DISTINCT customer_unique_id) AS customers_in_state
FROM customers
GROUP BY customer_state
ORDER BY customers_in_state DESC;

-- 3. Purchase frequency distribution by unique customer.
WITH customer_frequency AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS frequency
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    frequency AS number_of_orders,
    COUNT(*) AS customer_count
FROM customer_frequency
GROUP BY frequency
ORDER BY frequency;

-- 4. Customers with one recorded order vs repeat purchasers.
WITH customer_frequency AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS frequency
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    CASE WHEN frequency = 1 THEN 'One order' ELSE 'Repeat purchaser' END AS customer_type,
    COUNT(*) AS customer_count
FROM customer_frequency
GROUP BY 1
ORDER BY customer_count DESC;

-- 5. Recency distribution, fixed reference date: 17 October 2018.
WITH customer_recency AS (
    SELECT
        c.customer_unique_id,
        DATE '2018-10-17' - MAX(o.order_purchase_timestamp)::DATE AS recency_days
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    MIN(recency_days) AS min_recency_days,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY recency_days) AS q1_recency_days,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY recency_days) AS median_recency_days,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY recency_days) AS q3_recency_days,
    MAX(recency_days) AS max_recency_days
FROM customer_recency;

-- 6. Monetary value distribution by unique customer.
-- Monetary Value = sum of item prices; freight is excluded.
WITH customer_monetary_value AS (
    SELECT
        c.customer_unique_id,
        SUM(oi.price) AS monetary_value
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_unique_id
)
SELECT
    MIN(monetary_value) AS min_monetary_value,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY monetary_value) AS q1_monetary_value,
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY monetary_value) AS median_monetary_value,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY monetary_value) AS q3_monetary_value,
    MAX(monetary_value) AS max_monetary_value
FROM customer_monetary_value;

-- 7. RFM segmentation using PERCENT_RANK-based scoring.
-- Recency and Frequency include all orders. Monetary Value requires at least
-- one order_items row, so the INNER JOIN limits the scored population to 95,420
-- unique customers in the final documented output.
-- PERCENT_RANK keeps tied Recency/Monetary values in the same percentile band.
WITH customer_monetary_value AS (
    SELECT
        c.customer_unique_id,
        SUM(oi.price) AS monetary_value
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_unique_id
),
customer_recency AS (
    SELECT
        c.customer_unique_id,
        DATE '2018-10-17' - MAX(o.order_purchase_timestamp)::DATE AS recency_days
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
customer_frequency AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS frequency
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
rfm_scores AS (
    SELECT
        r.customer_unique_id,
        f.frequency,
        r.recency_days,
        m.monetary_value,
        LEAST(
            5,
            FLOOR(PERCENT_RANK() OVER (ORDER BY r.recency_days DESC) * 5)::INT + 1
        ) AS recency_score,
        CASE
            WHEN f.frequency = 1 THEN 1
            WHEN f.frequency = 2 THEN 2
            WHEN f.frequency = 3 THEN 3
            WHEN f.frequency BETWEEN 4 AND 5 THEN 4
            ELSE 5
        END AS frequency_score,
        LEAST(
            5,
            FLOOR(PERCENT_RANK() OVER (ORDER BY m.monetary_value ASC) * 5)::INT + 1
        ) AS monetary_score
    FROM customer_recency r
    JOIN customer_frequency f
        ON r.customer_unique_id = f.customer_unique_id
    JOIN customer_monetary_value m
        ON r.customer_unique_id = m.customer_unique_id
),
rfm_final AS (
    SELECT
        customer_unique_id,
        recency_score,
        frequency_score,
        monetary_score,
        recency_score + frequency_score + monetary_score AS rfm_score
    FROM rfm_scores
),
customer_segments AS (
    SELECT
        customer_unique_id,
        recency_score,
        frequency_score,
        monetary_score,
        rfm_score,
        CASE
            WHEN rfm_score BETWEEN 3 AND 5 THEN 'Low RFM'
            WHEN rfm_score BETWEEN 6 AND 8 THEN 'Mid RFM'
            WHEN rfm_score BETWEEN 9 AND 11 THEN 'High RFM'
            ELSE 'Top RFM'
        END AS customer_segment
    FROM rfm_final
)
SELECT
    customer_segment,
    COUNT(*) AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS share_of_scored_customers_pct
FROM customer_segments
GROUP BY customer_segment
ORDER BY customer_count DESC;

-- Final documented PERCENT_RANK result (95,420 scored customers):
-- Mid RFM: 48,206 (50.52%)
-- Low RFM: 23,750 (24.89%)
-- High RFM: 23,045 (24.15%)
-- Top RFM: 419 (0.44%)
-- These counts are based on the user's exported RFMusingLEAST.csv.
