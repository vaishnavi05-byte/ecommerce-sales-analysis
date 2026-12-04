# Interview walkthrough — Olist operations

## Five-minute demonstration

1. **Problem and scope (30 seconds):** historical delivered-order demand and delivery performance, with 96,478 dashboard orders. Original all-status source orders and item rows have different counts and grains.
2. **SQL (90 seconds):** open [the item roll-up](../sql/14_create_item_sales_views.sql), [dashboard view](../sql/23_create_dashboard_view.sql) and [category ranking](../sql/21_category_sales.sql). Explain aggregation before joins, `CASE` eligibility, `NULLIF`, CTEs and window functions.
3. **Evidence (60 seconds):** show 96,470 eligible deliveries, 6,534 late orders and the eight retained rows with missing actual dates. Open [build validation](build-validation.json) and [native reconciliation](native-validation.json).
4. **Dashboard (90 seconds):** use a state/month filter, switch chart metric, change the late-rate benchmark and inspect an order. Follow the exact [dashboard demonstration](dashboard-guide.md). The original Excel PivotCharts and slicers remain available.
5. **Recommendation and limits (30 seconds):** prioritize investigation of high-volume late-delivery destinations with sufficient samples; request operational causes before proposing a pilot. A descriptive benchmark gap is not a forecast of prevented delays.

## Questions to answer from the code

| Question | Answer to demonstrate |
|---|---|
| Why aggregate item rows before joining orders? | An order can have several items; a direct join followed by summing order money can multiply it. `order_item_totals` returns one row per order. |
| Why are 99,441 and 96,478 both used? | The first is the original all-status source count; the second is the delivered-order dashboard export. Explain its item/customer join scope rather than assuming every excluded row is cancelled. |
| Why is the late-rate denominator 96,470? | Eight delivered rows lack actual dates and cannot establish lateness; they remain in merchandise-sales totals. |
| What does `NULLIF` protect? | Empty strings before date conversion and zero denominators in ratios; show the actual expression in the relevant SQL. |
| What do the window functions do? | `DENSE_RANK` ranks category sales; `SUM(...) OVER ()` supplies a full result-set merchandise denominator. |
| Can category order counts be summed? | No. A single order can contain several categories; `COUNT(DISTINCT order_id)` within categories still overlaps across categories. |
| What is sales versus profit? | Merchandise value is item prices, excluding freight. The export has no product costs needed to estimate profit. |
| Does CI run MySQL and Desktop? | The current workflow rebuilds from the saved SQL CSV and checks native source/saved DAX evidence. It does not launch Desktop or recreate raw MySQL tables. |
| Which parts belong to SQL, Python and DAX? | SQL defines typed views, joins, eligibility and export. Python normalizes types/cents and basket bands. DAX recalculates measures under filters. |

## Practise without reading the answer

Write the item-to-order aggregation and the late-rate numerator/denominator from memory, then compare them to the committed SQL. Explain one `LEFT JOIN`, one unknown-category case and one non-additive distinct count. Use a chart filter to trace a result back to actual order IDs.

Describe only work and queries you can independently demonstrate. This is a historical public-data portfolio, with a committed snapshot rather than a live production deployment. [SQL review map](../sql/README.md) · [Data architecture](architecture.md) · [Data dictionary](data-dictionary.md).
