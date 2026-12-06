# Olist Operations Studio

**[Open the interactive dashboard](https://olist-operations-studio.vercel.app/)** · Public browser demo · No sign-in required

[Delivery change, stage and seller evidence](docs/decision-views.md)

**SQL / MySQL · Python · Power BI / DAX · Excel**

Analyze delivered-order sales, delivery reliability and destination-state demand using the public Olist dataset. This project brings together **29 SQL scripts**, Python validation, an interactive **five-page Power BI report** and an Excel dashboard with PivotTables, PivotCharts and slicers.

[Download Power BI report](https://github.com/vaishnavi05-byte/ecommerce-sales-analysis/raw/refs/heads/main/powerbi/OlistOperationsStudio.pbix) · [Open Excel workbook](dashboard/Ecommerce_Analysis_Dashboard.xlsx) · [Explore the SQL](sql/README.md) · [Key findings](#key-findings)

![Commerce overview: delivered-order sales, order counts and destination-state demand](docs/images/Commerce%20overview.png)

## The business question

Which destination states and order groups deserve an operations review when sales, basket sizes and delivery outcomes are considered together?

The original SQL workflow validates **99,441 source orders and 112,650 item rows**. The delivered-order report uses a committed **96,478-order snapshot**, covering purchases from September 2016 through August 2018. Source counts and report counts represent different populations.

## Key findings

| Finding | Verified result | Decision supported |
| --- | --- | --- |
| Delivery performance needs a defined denominator | **6,534 of 96,470 eligible orders were late: 6.77%** | Compare state-level rates alongside coverage rather than late counts alone |
| Missing dates must remain visible | **8 delivered orders** lack actual delivery dates | Keep their sales in financial totals and exclude them from delivery-rate denominators |
| Basket size and geography add context | **110,197 delivered items** across **27 destination states** | Inspect order value and delivery outcomes within comparable groups |
| Sales value is not profitability | Merchandise value is **13,221,498.11 source monetary units**, excluding freight | Review sales without inventing cost or profit measures |

Average order value is **137.04** and average elapsed delivery time is **12.56 days**. Late means the actual delivery calendar date was after its estimated date. [Metric definitions and source coverage](docs/data-dictionary.md).

## What I built

| Layer | Implementation | Review the work |
| --- | --- | --- |
| SQL | Raw-table quality checks, typed views, item aggregation before joins, order marts and delivery diagnostics | [Query guide](sql/README.md), [analysis layer](docs/sql-first-analysis.md) |
| Python | Typed reporting exports, integer-cent money handling, basket bands and source reconciliation | [Builder](scripts/build_dashboards.py), [verification](scripts/verify_native_results.py) |
| Power BI | Five native pages, 18 DAX measures, metric selection, benchmark controls and order inspection | [PBIX](powerbi/OlistOperationsStudio.pbix), [editable PBIP](powerbi/OlistOperations.pbip) |
| Excel | Power Query, PivotTables, PivotCharts and slicers in the companion workbook | [Excel workbook](dashboard/Ecommerce_Analysis_Dashboard.xlsx) |

```mermaid
flowchart LR
    A[Olist source data] --> B[MySQL views and checks]
    B --> C[Delivered-order export]
    C --> D[Python preparation]
    C --> E[Excel dashboard]
    D --> F[Power BI report]
```

Items are aggregated before joining to orders, so line items cannot multiply order-level sales. The report opens from its imported snapshot; raw Kaggle files and a live MySQL server are not needed to explore it. [Architecture and model decisions](docs/architecture.md).

## Explore the report

| Page | What to investigate |
| --- | --- |
| Commerce overview | Sales, orders and late-order measures over time and by state |
| Delivery watch | Historical lateness against an adjustable descriptive benchmark |
| State explorer | Destination-state outcomes with a minimum eligible-order sample |
| Basket economics | Order values and delivery outcomes by basket-size band |
| Order explorer | The actual order IDs and dates behind a selected result |

### Delivery reliability

![Delivery watch: eligible-order coverage, late-delivery outcomes and an adjustable benchmark](docs/images/Delivery%20watch.png)

<details>
<summary>View state, basket and order-level dashboards</summary>

### Destination states

![State explorer: state-level sales and delivery outcomes with a sample-size control](docs/images/State%20explorer.png)

### Basket economics

![Basket economics: order counts, values and delivery outcomes by basket band](docs/images/Basket%20economics.png)

### Order evidence

![Order explorer: filterable order-level delivery evidence](docs/images/Order%20explorer.png)

</details>

In Power BI Desktop, Ctrl-click navigation buttons and click chart bars normally. Click a selected chart element again to clear its filter. Reset clears the current page's slicers. [Dashboard controls](docs/dashboard-guide.md).

## Reproduce and verify

Open the PBIX or Excel workbook to explore their included snapshots. To rebuild and verify the editable Power BI source, clone the repository and run:

```bash
python scripts/build_dashboards.py
python scripts/validate_native_source.py
python scripts/verify_native_results.py
```

The Python workflow uses the standard library with Python 3.11+. For the editable report, run `python scripts/configure_data_path.py`, open `powerbi/OlistOperations.pbip`, and refresh.

[Complete setup and source details](docs/project-guide.md#reproduce-and-verify) · [MySQL execution guide](sql/README.md)

## Validation

**329 native DAX comparisons** reconcile the recorded Power BI results with the SQL-export CSV, including totals, 27 states, purchase months, basket groups and filtered benchmark examples. The MySQL analysis also checks its prepared export against all **96,478 order rows** and rejects a deliberately corrupted fixture.

[Native reconciliation](docs/native-validation.json) · [Executed SQL evidence](docs/sql-first-validation.json) · [Automated validation](https://github.com/vaishnavi05-byte/ecommerce-sales-analysis/actions/workflows/validate.yml)

CI rebuilds the source and checks saved native evidence. The screenshots show the actual Power BI report; desktop window notices are not report content.

## Scope and interpretation

The source is the [Brazilian E-commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). The delivered-order snapshot covers observed sales and delivery outcomes. It does not provide the fields needed to establish profit, promotion effects or customer retention. A chosen delivery target is a descriptive benchmark, not evidence of prevented delays or achieved savings.

Boundary months may be incomplete. Original raw-table counts are recorded validation figures; the committed export is the source that can be freshly recounted here. [Full methodology](docs/data-dictionary.md).

## Technical documentation

[Complete project guide](docs/project-guide.md) · [Architecture](docs/architecture.md) · [SQL implementation](docs/sql-first-analysis.md) · [Data dictionary](docs/data-dictionary.md) · [Interview walkthrough](docs/interview-walkthrough.md)

Portfolio by [Vaishnavi Bopche](https://github.com/vaishnavi05-byte).

Other projects: [Margin Atlas Decision Studio](https://github.com/vaishnavi05-byte/margin-atlas-mysql) · [Retail Customer Analytics](https://github.com/vaishnavi05-byte/retail-customer-analytics-sql-python-excel)
