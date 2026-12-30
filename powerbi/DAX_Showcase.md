# Power BI & DAX showcase

This file documents selected measures from the Olist Power BI model. The complete exported measure inventory contains 29 measures; the portfolio highlights four that demonstrate different analytical patterns.

## 1. Revenue Growth % — like-for-like time comparison

```dax
VAR Revenue2018 =
    CALCULATE(
        [Revenue],
        REMOVEFILTERS('Date'),
        'Date'[Year] = 2018,
        'Date'[Month Number] <= 8
    )

VAR Revenue2017 =
    CALCULATE(
        [Revenue],
        REMOVEFILTERS('Date'),
        'Date'[Year] = 2017,
        'Date'[Month Number] <= 8
    )

RETURN
    DIVIDE(
        Revenue2018 - Revenue2017,
        Revenue2017
    )
```

**What it does:** compares January–August 2018 with January–August 2017 after clearing the current Date filter. It is a fixed like-for-like comparison for the reporting period, not a fully dynamic prior-year measure.

## 2. Sales Contribution — category share

```dax
DIVIDE(
    [Revenue],
    CALCULATE(
        [Revenue],
        ALL('public product_category_name_translation')
    )
)
```

**What it does:** calculates category revenue as a share of the total across categories while preserving other report filters. In this model, Revenue is the sum of `order_items[price]` and excludes freight.

## 3. R Score — ranking-based recency scoring

```dax
VAR CustomerRank =
    RANKX(
        ALL('public customers'[customer_unique_id]),
        [Recency Days],
        ,
        ASC,
        SKIP
    )

VAR TotalCustomers =
    CALCULATE(
        [Customers],
        ALL('public customers'[customer_unique_id])
    )

VAR RGroup =
    CEILING(
        DIVIDE(CustomerRank, TotalCustomers) * 5,
        1
    )

RETURN
    6 - RGroup
```

**What it does:** ranks customers by Recency Days in ascending order, assigns five rank bands, then reverses the band so that more recent purchasing receives a higher score. The use of `SKIP` means ties can create uneven segment sizes. Recency uses a fixed historical reference date of 17 October 2018.

## 4. RFM Customer % — filter-context control

```dax
DIVIDE(
    [RFM Customer Count],
    CALCULATE(
        [RFM Customer Count],
        REMOVEFILTERS('Customer RFM'[RFM Segment])
    )
)
```

**What it does:** calculates each segment's share of the scored RFM customer population by removing only the RFM Segment filter from the denominator while retaining other filter context.

## Model and report scope

- 29 DAX measures are organized in the Power BI model.
- Current report pages: `OVERALL` (Business Performance) and `RFMM` (Customer RFM).
- The semantic model includes selected marketplace source tables plus Date, Customer RFM and _Measure tables.
- A dedicated Product report page is not included in the current PBIX. Product-category findings are part of the SQL analysis and Sales Contribution is available as a DAX measure.
- The SQL AOV and Power BI AOV use different Orders denominators. Power BI Orders is a distinct count of order IDs from the orders table; the SQL analysis uses item-linked orders after joining order_items. Interpret them within their respective definitions.
