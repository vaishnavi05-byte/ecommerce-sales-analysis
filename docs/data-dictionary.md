# Dataset inventory and data dictionary

## Source and approximate data volume

Source: [Brazilian E-commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). The project uses a historical public dataset, not current company operations.

**Approximately 100K source orders and 113K item rows; the delivered-order dashboard contains approximately 96K orders.** Keep source counts and dashboard counts separate.

| Dataset / analytical scope | Rows / count | Evidence and grain |
|---|---:|---|
| Original Olist source orders | 99,441 | Historical project validation; one source order, all statuses |
| Original Olist source item rows | 112,650 | Historical project validation; one order-item row |
| Committed `dashboard_orders.csv` | 96,478 | Recounted; one delivered order |
| Derived `Orders.csv` | 96,478 | Recounted; same orders with typed/derived fields |
| Items represented in delivered orders | 110,197 | Sum of `item_count`, not dashboard row count |
| Delivery-eligible orders | 96,470 | Sum of `delivery_eligible` |
| Orders missing actual delivery dates | 8 | Retained in sales; excluded from delivery denominators |
| Destination states | 27 | Distinct `customer_state` values |

The committed dashboard covers purchases from **15 September 2016 to 29 August 2018**. Its SQL-export CSV is approximately **7.9–8.0 MB**; the typed Power BI CSV is approximately **9.0–9.2 MB**, uncompressed decimal MB; byte sizes vary with LF/CRLF line endings. These are two representations of the same delivered-order snapshot, not additional transactions. Original raw-table counts are historical validation figures; the raw files are not available here for a fresh recount.

## Committed SQL exports

| File | Rows | Grain / key |
|---|---:|---|
| `dashboard_orders.csv` | 96,478 | One delivered order; `order_id` |
| `monthly_delivery_performance.csv` | 23 | One observed purchase month |
| `state_delivery_performance.csv` | 27 | One destination state |
| `overall_sales_performance.csv` | 1 | One delivered-scope total |
| `category_sales_performance.csv` | 74 | One category label, including Unknown |
| `state_sales_performance.csv` | 27 | One destination state |

Counts exclude CSV headers. These summaries overlap the same orders; adding their rows or monetary totals would double-count the source. The category file contains 73 named labels plus Unknown. The SQL scripts cover additional raw source tables, but their row counts are not asserted here without committed raw data or saved count results.

## Delivered-order export fields

| Field | Meaning / contract |
|---|---|
| `order_id` | Unique order key; one row per delivered order |
| `purchase_date` | Purchase calendar date |
| `purchase_year`, `purchase_month` | Year and sortable `YYYY-MM` label; boundary months can be incomplete |
| `customer_state` | Normalized destination state code; 27 observed values |
| `order_count` | Constant 1 for a delivered-order row |
| `item_count` | Number of item rows in the order, aggregated before joining |
| `merchandise_value` | Sum of item prices; excludes freight; not total payments or profit |
| `delivery_eligible` | 1 when required dates and sequence checks pass, otherwise 0 |
| `late_order` | 1 for an eligible delivery whose actual calendar date exceeds the estimated date |
| `eligible_delivery_seconds` | Purchase-to-delivery elapsed seconds for eligible orders, otherwise 0 |

`data/powerbi/Orders.csv` keeps the reporting attributes, replaces `merchandise_value` with integer `merchandise_cents`, and adds `delivery_outcome` and `basket_band`. It omits the redundant `order_count`. Basket labels are `1 item`, `2 items`, `3-4 items` and `5+ items`. Outcome labels are `On time`, `Late` and `Missing actual date`.

## Metric contracts

| Metric | Calculation / scope |
|---|---|
| Delivered orders | Row count / unique order count in the committed delivered snapshot |
| Merchandise sales | Sum of merchandise value, excluding freight |
| Average order value | Merchandise sales ÷ delivered orders |
| Late rate | Late orders ÷ eligible deliveries; 6,534 ÷ 96,470 = 6.77% after rounding |
| Average delivery days | Eligible delivery seconds ÷ eligible orders ÷ 86,400 |
| Missing actual dates | Delivered orders minus eligible deliveries for this validated snapshot |
| Orders above target | `max(0, late orders − eligible orders × selected target rate)`; may be fractional |
| State sales share | Selected state sales ÷ sales with the state filter removed; other filters retained |
| Sample-qualified late rate | Late rate only when the selected eligible-order minimum is met |

The source amounts are Brazilian Olist merchandise values; the existing report uses unlabelled source monetary units. No currency conversion is applied. Customer retention, cancellation rates, product margins, payment attribution and seller/review outcomes cannot be inferred from this delivered-only export. No costs or profit estimates are invented.

## Verification and lineage

[SQL export definition](../sql/23_create_dashboard_view.sql) documents item aggregation, joins and date eligibility. [Build validation](build-validation.json) records the source SHA-256 and exact dashboard totals. [Native validation](native-validation.json) reconciles saved Power BI engine results. [Architecture](architecture.md) separates the original raw-data workflow from the reproducible committed snapshot.
