# SQL-first operations analysis

The delivered-order snapshot now has a complete executable SQL analysis and dashboard-preparation path. Python remains available for independent validation and report authoring, and all Python files remain counted in the repository language statistics.

## Execute

Select the MySQL database containing `dashboard_orders`, created by the original `sql/23_create_dashboard_view.sql`. Run SQL files **24–27**, then **29** for frozen-snapshot assertions. Run the business SELECTs in **28** individually. The new `operations_` views and assertion procedure do not change source tables, the original dashboard view, Excel, native report definitions or committed CSVs.

| File | Purpose |
|---|---|
| 24_sql_order_mart.sql | Exact integer cents, basket bands, outcome labels, executive totals and the twelve-column native export contract |
| 25_sql_operations_marts.sql | State/basket/outcome marts, full month spine, partial-boundary guards and state concentration |
| 26_sql_delivery_diagnostics.sql | All report benchmark/sample options, descriptive Wilson intervals, nearest-rank delivery percentiles and state/month evidence |
| 27_sql_quality_contracts.sql | Key, date, money and flag checks; source/export and partition reconciliation |
| 28_sql_business_review.sql | Eleven executable business investigations and the SQL-prepared export SELECT |
| 29_sql_snapshot_assertions.sql | Exact delivered/eligible/late counts, sales, SP filter, benchmark and interval/percentile boundaries |

`operations_powerbi_export` has the same twelve fields as `data/powerbi/Orders.csv`. All 96,478 order rows were compared field by field. This supplies a SQL alternative to the preparation portion of `scripts/build_dashboards.py`; the Python report-authoring path is retained. Existing PBIX, Excel, visuals and charts remain unchanged, and the saved report continues to use its imported snapshot.

## Run without raw Kaggle files

The **Execute SQL analytics** workflow loads `data/processed/dashboard_orders.csv` into an isolated MySQL 8.4 service using `sql/tests/load_snapshot.sql`, applies the new SQL, calls the assertions, and checks that a deliberate flag corruption fails and rolls back. Raw all-status source tables are not reimported. Its uploaded TSV artifact records actual MySQL query results.

For a local fixture, create a new empty test database, copy the delivered-order CSV into a `fixture/` directory, enable LOCAL INFILE on the temporary test server/client, and run the test loader from that directory's parent. It creates a table named `dashboard_orders` in that empty database; it must not be used against the original schema where that name is already a view. CSV line endings must match the committed CRLF fixture.

## Verification and interpretation

[Executed SQL evidence](sql-first-validation.json) records row equivalence, independently checked state percentiles, frozen metric contracts and rollback mutation tests. Existing saved DAX and Desktop verification are separate evidence; this release adds actual SQL execution.

The full month spine includes a zero-order month, while the existing charts retain their original observed-month presentation. Monthly growth is blank across partial boundary months. Percentiles use eligible elapsed seconds and the nearest-rank definition. Rate intervals are descriptive. A benchmark gap is an order-equivalent difference, not prevented delays. Merchandise value excludes freight and is not profit. Category, payment, retention and seller analysis cannot be invented from the delivered-order export.
