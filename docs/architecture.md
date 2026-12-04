# Data architecture and analytical model

## Data pipeline

```mermaid
flowchart LR
  A["External Olist CSVs"] --> B["MySQL raw tables and quality checks"]
  B --> C["Typed views and item totals per order"]
  C --> D["Delivered-order dashboard view"]
  C --> E["Monthly, state and category SQL exports"]
  D --> F["Committed dashboard_orders.csv"]
  F --> G["Original Excel Power Query and PivotCharts"]
  F --> H["Python typed Orders.csv and audit fingerprint"]
  H --> I["Power BI: 18 measures and 5 pages"]
  I --> J["329 saved native DAX comparisons to SQL export"]
```

The raw-to-SQL steps describe the original project. Raw Kaggle files and a running MySQL database are not required to explore the included snapshots. The reproducible Power BI path starts from the committed SQL export; neither report queries a hosted live database.

| Layer | Files / logic | Result |
|---|---|---|
| External source | Olist public dataset, downloaded separately | Orders, customers, items, products and category translations used by the original SQL workflow |
| Database and quality | `sql/01_`–`sql/03_`, customer/item/product load and quality scripts | MySQL raw tables; key, missing-field and date inspections |
| Typed views | `sql/04_create_orders_view.sql` | Typed purchase, actual-delivery and estimated dates |
| Grain protection | `sql/14_create_item_sales_views.sql` | Aggregate item counts and merchandise value once per order |
| SQL analysis/export | `sql/05_`–`sql/23_` | Delivery, sales, state/category summaries and delivered-order dashboard view |
| Committed snapshot | `data/processed/dashboard_orders.csv` | One row per delivered order; reproducible source for the included Power BI suite |
| Excel | `dashboard/Ecommerce_Analysis_Dashboard.xlsx` | Existing Power Query, PivotTables, PivotCharts and slicers |
| Python preparation | `scripts/build_dashboards.py` | Integer cents, explicit basket bands, delivery labels and `docs/build-validation.json` |
| Power BI | `powerbi/OlistOperations.SemanticModel/`, `OlistOperations.Report/` | Four imported tables, 18 measures and five native pages |
| QA | `tests/native_checks.dax`, `scripts/verify_native_results.py` | Saved engine results checked against the original SQL export |

## Original SQL joins

```mermaid
flowchart LR
  I["raw_order_items: many lines per order"] --> T["order_item_totals: one row per order"]
  O["orders_analysis: one row per order"] --> J["Join order totals and raw_customers"]
  T --> J
  C["raw_customers: customer_id key"] --> J
  J --> D["dashboard_orders: delivered orders only"]
  P["raw_products and category translation"] --> K["Separate category-sales analysis"]
  I --> K
```

Item aggregation precedes order/customer joins, so multiple items cannot multiply order-level counts. Category exports have a separate grain: one order can contain multiple categories, and category order counts must not be summed as unique orders. The five-page Power BI report does not import a product/category fact or payment/review/seller data.

## Power BI model

The model intentionally uses one flattened fact table, `Orders`, and three **disconnected controls**, `Metric`, `Target` and `MinimumSample`. There are no model relationships. This matches the delivered-order export's available fields; it is not a multi-fact star schema.

| Table | Role |
|---|---|
| `Orders` | 96,478 delivered orders, with purchase time, destination, basket, merchandise amount and delivery flags |
| `Metric` | Select merchandise sales, delivered orders or late orders |
| `Target` | Adjustable late-rate benchmark, default 5% |
| `MinimumSample` | Minimum eligible orders for state comparisons, default 100 |

Power Query reads `Orders.csv` through the `DataFolder` parameter. Monetary values are integer cents, divided by 100 in measures. Elapsed delivery time is stored in seconds and divided by eligible orders × 86,400 for mean days. Rates recalculate from numerator and denominator under the active filter.

## Eligibility and interactions

Delivery eligibility requires purchase, actual and estimated dates and valid sequences. Late means actual delivery **calendar date** exceeds estimated calendar date. Eight orders with missing actual dates remain visible in delivered-order sales totals and are excluded from delivery rates.

Chart selections cross-filter the current page. Slicers are page-specific. Reset clears current-page slicers; it does not clear a selected chart bar or reset the whole report. The delivery target is a descriptive benchmark. `max(0, late − eligible × target)` is an order-equivalent gap, not achieved savings or a prediction.

## Reproduction and evidence

From this repository, run `python scripts/build_dashboards.py`, `python scripts/validate_native_source.py` and `python scripts/verify_native_results.py`. The builder can regenerate report source, so preserve custom report edits before intentionally rebuilding. To refresh an existing PBIP in a new folder, run only `python scripts/configure_data_path.py`, open the PBIP and refresh in Desktop.

The imported PBIX snapshot opens without the raw Kaggle download or MySQL. Rebuilding the original SQL workflow requires separately obtained source files and the numbered SQL load steps. GitHub Actions checks source and saved native evidence; it does not launch Power BI Desktop. Existing [QA](quality-assurance.md) records the original Desktop checks and 329 numeric comparisons. See [data dictionary](data-dictionary.md) for volumes and fields.
