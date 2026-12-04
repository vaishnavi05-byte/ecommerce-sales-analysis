# Olist Operations Studio

**SQL / MySQL · Python · Power BI / DAX · Excel**

**Review the SQL:** [Query guide, business questions and execution order](../sql/README.md) · [Interview walkthrough](../docs/interview-walkthrough.md)

**Five interactive native Power BI pages, 18 DAX measures and the original Excel dashboard, built from the project's audited MySQL order export.**

[Download the native PBIX](../powerbi/OlistOperationsStudio.pbix) · [Editable Power BI project](../powerbi/OlistOperations.pbip) · [Dashboard guide](../docs/dashboard-guide.md) · [Validation](../docs/native-validation.json)

![Commerce overview](../docs/images/Commerce%20overview.png)

**Verified on Windows and Linux:** [GitHub Actions passed](https://github.com/vaishnavi05-byte/ecommerce-sales-analysis/actions/runs/45723282094) for the functional release `9f1e51d`. The workflow rebuilds the source and checks saved native evidence; it does not launch Power BI Desktop.

## SQL analysis implementation

The project includes an independently executable SQL analysis layer, with source-to-mart contracts and a MySQL integration workflow. [SQL implementation, execution steps and evidence](../docs/sql-first-analysis.md).

## Project guide

[Data volume](#approximate-data-volume) · [Architecture](#data-architecture) · [Repository structure](#repository-structure) · [Data dictionary](../docs/data-dictionary.md) · [Reproduce](#reproduce-and-verify) · [Gallery](#gallery)

## Business purpose and tools

This project helps an e-commerce operations analyst compare delivered-order sales, destination-state demand, delivery delays and basket sizes, then inspect the orders behind each result.

| Layer | Tools and responsibility |
|---|---|
| Source and database | Public Olist CSVs, MySQL quality checks and analytical views |
| Preparation | SQL order-level export; Python standard-library typing and reconciliation |
| BI and calculations | Power Query, native Power BI and 18 DAX measures |
| Excel companion | Original PivotTables, PivotCharts and slicers |
| Verification | Saved native DAX evidence and GitHub Actions on Windows / Linux |

## Explore the dashboards

The original single Excel dashboard has been complemented by an original, five-page Power BI suite. Plum, lilac and mint colours, rounded chart panels, a persistent navigation rail and compact KPI cards keep the pages consistent.

| Page | Business question and interaction |
|---|---|
| Commerce overview | How do merchandise sales and demand vary? Switch sales/orders/late orders; select a month or destination state. |
| Delivery watch | Where does historical lateness exceed a chosen benchmark? Change the late-rate target and inspect the eligible denominator and missing dates. |
| State explorer | Which destinations deserve investigation? Adjust the minimum eligible-order sample and compare rates alongside sales and elapsed delivery days. |
| Basket economics | How do basket sizes differ in volume, order value and delivery outcomes? Filter basket bands and inspect the underlying counts. |
| Order explorer | Which orders support the selected result? Filter by state, date and delivery outcome, then inspect the actual order IDs. |

These are analytical report pages in Power BI Desktop. The repository does not claim a hosted Power BI Service deployment.

Open **[OlistOperationsStudio.pbix](../powerbi/OlistOperationsStudio.pbix)** in current Power BI Desktop; imported snapshot data is included. For the editable PBIP, run `python scripts/configure_data_path.py`, open the project and select **Home → Refresh**.

In Desktop, Ctrl-click navigation/reset buttons; click chart bars normally. Selecting a chart filters its page; click the same item again to clear it. Reset clears current-page slicers, not chart selections or every page. Filters are intentionally page-specific. Tables scroll and retain full order evidence.

## Source and validated scope

Source: [Brazilian E-commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), historical 2016–2018 data. The original MySQL scripts validate **99,441 orders and 112,650 item rows**. Items are aggregated before order joins to avoid multiplying order counts and sales.

The committed `data/processed/dashboard_orders.csv` is the authoritative SQL export for this dashboard. It contains one row per **delivered** order. The original raw Kaggle files are not bundled here. This suite does not report cancellation, customer retention, product profit, reviews or payment attribution from fields absent from that export.

| Full dashboard snapshot | Value |
|---|---:|
| Delivered orders | 96,478 |
| Merchandise sales, excluding freight | 13,221,498.11 source monetary units |
| Delivered items | 110,197 |
| Average order value | 137.04 |
| Eligible delivery orders | 96,470 |
| Late orders | 6,534 |
| Late-delivery rate | 6.77% |
| Average elapsed delivery time | 12.56 days |
| Missing actual delivery dates | 8 |

Late means the actual delivery **calendar date** was after the estimated calendar date. Delivery eligibility was calculated in SQL using required dates and valid sequences. Rates use eligible orders; the eight missing actual delivery dates remain visible and are excluded from delivery denominators. Elapsed days include fractional days. Boundary months are retained and may be incomplete; they are not presented as comparable growth periods.

Merchandise sales exclude freight and are not profit. No cost or margin is invented. A target is an adjustable descriptive benchmark: `max(0, late orders − eligible orders × target rate)` is the order-equivalent gap, potentially fractional, not a predicted number of prevented delays or achieved savings.

## Approximate data volume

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

[Complete export inventory, field definitions and metric contracts](../docs/data-dictionary.md)

## Data architecture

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

The Power BI model has one flattened `Orders` table and three disconnected controls (`Metric`, `Target`, `MinimumSample`). It has **no relationships**. [Full pipeline, original SQL joins and model decisions](../docs/architecture.md).

## Repository structure

```text
ecommerce-sales-analysis/             # branch: main
├── README.md
├── sql/                              # 29 numbered MySQL scripts + test loader
│   ├── 01_create_database.sql
│   ├── 02_create_raw_orders.sql
│   ├── 03_orders_quality_checks.sql
│   ├── 04_create_orders_view.sql
│   ├── 14_create_item_sales_views.sql # aggregate items before joining orders
│   ├── 20_create_product_category_view.sql
│   ├── 23_create_dashboard_view.sql   # delivered-order export contract
│   ├── 24_sql_order_mart.sql          # SQL-prepared native export contract
│   ├── 25_sql_operations_marts.sql
│   ├── 26_sql_delivery_diagnostics.sql
│   ├── 27_sql_quality_contracts.sql
│   ├── 28_sql_business_review.sql
│   ├── 29_sql_snapshot_assertions.sql
│   └── tests/load_snapshot.sql       # isolated MySQL fixture loader
├── data/
│   ├── processed/
│   │   ├── dashboard_orders.csv      # authoritative 96,478-order SQL export
│   │   ├── monthly_delivery_performance.csv
│   │   ├── state_delivery_performance.csv
│   │   ├── overall_sales_performance.csv
│   │   ├── category_sales_performance.csv
│   │   ├── state_sales_performance.csv
│   │   └── README.md
│   └── powerbi/Orders.csv            # typed, derived copy for native Power BI
├── dashboard/
│   ├── Ecommerce_Analysis_Dashboard.xlsx  # original PivotCharts and slicers
│   └── README.md
├── powerbi/
│   ├── OlistOperationsStudio.pbix    # current self-contained 5-page report
│   ├── OlistOperations.pbip
│   ├── OlistOperations.Report/       # native PBIR visuals and navigation
│   └── OlistOperations.SemanticModel/# TMDL tables, Power Query and DAX
├── scripts/
│   ├── build_dashboards.py           # rebuild from the SQL export
│   ├── configure_data_path.py
│   ├── validate_native_source.py
│   └── verify_native_results.py
├── authoring/                        # committed report/visual templates
├── tests/native_checks.dax
├── docs/
│   ├── architecture.md
│   ├── data-dictionary.md
│   ├── dashboard-guide.md
│   ├── quality-assurance.md
│   ├── build-validation.json
│   ├── native-dax-results.json
│   ├── native-validation.json
│   └── images/                      # existing five-page dashboard gallery
└── .github/workflows/validate.yml
```

Selected files are shown; the full numbered SQL sequence remains in `sql/`. Raw Olist source files are downloaded separately and are not bundled in this repository.

## Reproduce and verify

Python 3.11+; standard library only:

```powershell
python scripts/build_dashboards.py
python scripts/validate_native_source.py
python scripts/verify_native_results.py
```

The builder preserves the unchanged SQL export, converts money to integer cents and derives explicit basket bands and delivery outcomes. It generates the editable model and report source, not a fabricated PBIX. The PBIX is saved by Power BI Desktop after refresh.

**329 numeric comparisons** reconcile actual local Power BI engine results with the SQL CSV export: totals, 27 states, purchase months, basket sizes, a filtered SP/10% target example and the minimum-sample guard. See [the executed DAX queries](../tests/native_checks.dax), [saved engine results](../docs/native-dax-results.json), [build fingerprint](../docs/build-validation.json) and [native reconciliation](../docs/native-validation.json). CI rechecks saved evidence and source bindings; it does not launch Desktop. The official authoring CLI report separately records any unavailable-schema warnings.

The original **[Excel workbook](../dashboard/Ecommerce_Analysis_Dashboard.xlsx)** and [29 numbered MySQL scripts](../sql) remain available. The workbook retains its PivotTables, PivotCharts and slicers.

## Gallery

![Delivery watch](../docs/images/Delivery%20watch.png)
![State explorer](../docs/images/State%20explorer.png)
![Basket economics](../docs/images/Basket%20economics.png)
![Order explorer](../docs/images/Order%20explorer.png)

Screenshots are captures of the actual Power BI Desktop reports. A Desktop recovery notification may appear above the report canvas; it is not part of the dashboard.
