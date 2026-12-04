# SQL review guide — Olist sales and delivery analysis

**Dialect:** MySQL 8+ · **Database:** `ecommerce_analysis` · **23 original source scripts + six SQL analysis scripts (24–29)** · **Historical source:** 99,441 orders and 112,650 item rows · **Included dashboard:** 96,478 delivered orders.

## Review by analytical skill

| Business question / SQL skill | Source | What to explain |
|---|---|---|
| How are raw text dates typed? | [04_create_orders_view.sql](04_create_orders_view.sql) | `TRIM`, `NULLIF`, `STR_TO_DATE`, normalized status and reusable view |
| Which records qualify for delivery analysis? | [03_orders_quality_checks.sql](03_orders_quality_checks.sql), [05_delivery_performance.sql](05_delivery_performance.sql) | Missing dates, valid sequences, calendar-date lateness and explicit denominators |
| How do delivery rates differ by month/state? | [06_delivery_by_month.sql](06_delivery_by_month.sql), [10_delivery_by_state.sql](10_delivery_by_state.sql) | Grouping, customer join, count-weighted rates and elapsed days |
| Why are sales aggregated at order grain? | [14_create_item_sales_views.sql](14_create_item_sales_views.sql) | Item typing; `GROUP BY order_id` before joining order-level data |
| What are delivered sales and average order value? | [15_sales_performance.sql](15_sales_performance.sql), [16_sales_by_month.sql](16_sales_by_month.sql) | Delivered-only scope; merchandise versus freight; AOV from order totals |
| Which categories dominate merchandise sales? | [20_create_product_category_view.sql](20_create_product_category_view.sql), [21_category_sales.sql](21_category_sales.sql) | Translation join, unknown labels, CTE, `DENSE_RANK`, window total and `COUNT(DISTINCT)` |
| Which destination states contribute most? | [22_sales_by_state.sql](22_sales_by_state.sql) | State-level orders, items, merchandise value, AOV and share |
| How is the dashboard source built? | [23_create_dashboard_view.sql](23_create_dashboard_view.sql) | Join typed orders, item totals and customers; one row per delivered order; eligibility flags and seconds |

## Build order from original raw data

The raw Kaggle files are **not bundled**. To recreate the original MySQL workflow, download the [Olist source](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), then follow the numbered groups below.

| Scripts | Action / prerequisite |
|---|---|
| 01–06 | Create database and raw orders table; import the orders CSV before running quality checks, typed view and delivery analysis |
| 07–10 | Create/load customers, validate keys and state codes, then join state delivery results |
| 11–16 | Create/load items, check IDs/money, aggregate to order totals, then calculate sales |
| 17–22 | Create/load products and category translation, inspect missing labels, then calculate category and state sales |
| 23 | Create and validate `dashboard_orders`; export its ordered SELECT result to CSV |

The raw-orders import is a manual MySQL/Workbench step; the project has no `LOAD DATA` statement for that table. Customer/item/product load scripts contain the original development machine's server `Uploads` path. Change each `LOAD DATA INFILE` path to your server-approved directory. Use an empty target table for first-time imports and ensure the server account can read the files. Run in a dedicated project database.

To explore the included reports, use the committed export directly; a new raw import is optional. The Power BI rebuild starts from `data/processed/dashboard_orders.csv`. Original source counts are recorded project figures, rather than a newly reimported validation run.

## Evidence and interview demonstration

Open [23_create_dashboard_view.sql](23_create_dashboard_view.sql), then [the committed CSV](../data/processed/dashboard_orders.csv). Its 96,478 unique delivered orders include 96,470 delivery-eligible orders, 6,534 late orders and eight missing actual dates. The rate is **6,534 / 96,470 = 6.77%**, not late orders divided by every delivered row. Merchandise sales exclude freight and total **13,221,498.11 source monetary units**.

[Build fingerprint](../docs/build-validation.json) and [329 saved native DAX comparisons](../docs/native-validation.json) connect the SQL export to the five-page Power BI report. These checks do not re-execute the raw MySQL import. See [interview walkthrough](../docs/interview-walkthrough.md), [architecture](../docs/architecture.md) and [field dictionary](../docs/data-dictionary.md).


## SQL-first implementation

[Read the executable SQL analysis guide](../docs/sql-first-analysis.md) for the new marts, contracts, fixture-based MySQL workflow and preserved dashboard behavior.
