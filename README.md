# Olist E-commerce Analytics | SQL Portfolio Pack

This repository contains a cleaned, organized SQL handover for the Olist e-commerce case study.

## Project scope

The analysis explores business performance, product performance, customer purchasing behavior, monetary value, and RFM segmentation using PostgreSQL.

## Repository structure

| File | Purpose |
| --- | --- |
| `01_schema.sql` | Creates the nine relational tables in PostgreSQL. |
| `02_data_validation.sql` | Row counts, key uniqueness, relationship checks, category mapping checks, and timestamp coverage. |
| `03_business_performance.sql` | Comparable Jan-Aug 2017 vs Jan-Aug 2018 performance, monthly trends, category composition, and delivered-order sensitivity. |
| `04_product_analysis.sql` | Product and category sales value, item-record counts, ASP, contribution, and category-mapping diagnostics. |
| `05_customer_analytics.sql` | Customer profile, frequency, Recency, Monetary Value, and final PERCENT_RANK-based RFM segmentation. |

## Dataset source

**Brazilian E-Commerce Public Dataset by Olist (Kaggle)**  
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

The dataset is published under the **CC BY-NC-SA 4.0** license. Attribute Olist and retain the license terms when redistributing adapted dataset material. The raw dataset files are not included in this repository.

## Suggested run order

1. Create an empty PostgreSQL database named `P1_Olist`.
2. Run `01_schema.sql`.
3. Import the nine CSV files into their matching tables. In `psql`, use `\\copy` with the actual local file path. Load parent tables before dependent tables: customers, sellers, category translation, geolocation, products, orders, order items, order payments, and order reviews.
4. Run `02_data_validation.sql` and inspect all result sets.
5. Run `03_business_performance.sql`, `04_product_analysis.sql`, and `05_customer_analytics.sql`.

Example import command (replace the path with the local file path):

```sql
\\copy customers FROM '/path/to/olist_customers_dataset.csv' WITH (FORMAT CSV, HEADER TRUE);
```

## Metric definitions

- **Item sales value:** `SUM(order_items.price)`. Freight is excluded. The main analysis includes all order statuses unless a delivered-only sensitivity query is explicitly used.
- **Orders in orders table:** distinct `orders.order_id` in the selected date window.
- **Orders with item records:** distinct orders that have a matching row in `order_items`.
- **AOV:** item sales value divided by distinct orders with item records, not all rows in `orders`.
- **Item records:** `COUNT(*)` on `order_items`. This is not a physical unit quantity.
- **Customer identity:** `customer_unique_id` consolidates different `customer_id` records belonging to the same customer.
- **Customer Monetary Value:** sum of item prices by `customer_unique_id`; freight is excluded. It is not profit, net revenue, or CLV.
- **RFM reference date:** 17 October 2018. Recency and Monetary scores use `PERCENT_RANK()` mapped to 1-5 with `FLOOR(percent_rank * 5) + 1` and capped at 5. Frequency uses the project's custom order-count bands.

## RFM output reference

The `PERCENT_RANK()` output exported for this project contains 95,420 scored customers:

| Segment | Customers | Share |
| --- | ---: | ---: |
| Mid RFM | 48,206 | 50.52% |
| Low RFM | 23,750 | 24.89% |
| High RFM | 23,045 | 24.15% |
| Top RFM | 419 | 0.44% |

Tied Recency and Monetary values remain in the same score band, so segment sizes are not forced to be equal. The 676 unique customers without associated `order_items` records are excluded from RFM by the Monetary Value inner join.

## Important analytical limitations

- The monthly queries use January-August in both years for like-for-like comparison. Do not compare a full 2017 year with only eight months of 2018 as a YoY period.
- Product category ASP and volume are based on item records. `COUNT(*)` is not a quantity column.
- The English-label category query groups genuinely NULL category values and untranslated labels into one NULL English-label group. Use the category-mapping diagnostic to inspect this limitation.
- Customer frequency and Recency include all order statuses; Monetary Value includes item rows from all statuses. Cancelled and unavailable orders can therefore influence some customer metrics.
- State counts are customer-state combinations, not mutually exclusive unique customer counts.

## Execution status

The SQL has been reorganized and statically reviewed for consistency with the case-study definitions and exported RFM output. It has **not been executed against the project's PostgreSQL database in this packaging step**. Run the scripts in `P1_Olist` and verify the result sets before treating this repository as an independently reproduced analysis.
