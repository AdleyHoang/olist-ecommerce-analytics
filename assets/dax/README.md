# DAX Portfolio Snippets

The four SVGs in this folder are presentation-ready renderings of selected measures from the Olist Power BI model. The copyable formulas and measure explanations are documented in [DAX_Showcase.md](../../powerbi/DAX_Showcase.md).

| Asset | Measure | Demonstrates |
|---|---|---|
| `olist-dax-growth-display.svg` | Revenue Growth % | Like-for-like comparison with `CALCULATE`, `REMOVEFILTERS`, `VAR` and `DIVIDE` |
| `olist-dax-sales-contribution-v2.svg` | Sales Contribution | Category contribution with `ALL` and filter-context preservation |
| `olist-dax-r-score-display.svg` | R Score | Ranking-based RFM scoring with `RANKX`, `ALL`, `CEILING` and `SKIP` |
| `olist-dax-rfm-share-display.svg` | RFM Customer % | Segment share calculation with `REMOVEFILTERS` |

These are selected examples, not the full 29-measure inventory. The source PBIX remains the authoritative executable model.
