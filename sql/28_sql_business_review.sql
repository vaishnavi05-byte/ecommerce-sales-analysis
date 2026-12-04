-- Run after applying SQL files 24 through 27. Reports and charts are unchanged.
-- 1. Executive totals: merchandise value excludes freight and is not profit.
SELECT
    delivered_orders,
    unique_orders,
    merchandise_cents / 100 AS merchandise_sales,
    aov_cents / 100 AS average_order_value,
    items,
    items_per_order,
    eligible_deliveries,
    late_orders,
    late_rate,
    average_delivery_days,
    missing_actual_dates
FROM operations_snapshot;

-- 2. Calendar-month demand; growth for partial boundary months remains NULL.
SELECT
    purchase_month,
    partial_boundary_month,
    delivered_orders,
    merchandise_cents / 100 AS merchandise_sales,
    late_rate,
    comparable_month_growth_rate
FROM operations_monthly_changes
ORDER BY month_start;

-- 3. Sales concentration and operational service rates have separate meanings.
SELECT
    customer_state,
    sales_rank,
    delivered_orders,
    merchandise_cents / 100 AS merchandise_sales,
    sales_share,
    cumulative_sales_share,
    eligible_deliveries,
    late_rate,
    average_delivery_days
FROM operations_state_concentration
ORDER BY deterministic_sales_position;

-- 4. Retain count-weighted state rates and suppress small-sample comparisons.
SELECT
    customer_state,
    eligible_deliveries,
    late_orders,
    sample_qualified,
    sample_qualified_late_rate,
    target_late_rate,
    late_rate_gap,
    order_equivalent_gap
FROM operations_state_targets
WHERE minimum_eligible_orders = 100 AND target_percent = 5
ORDER BY order_equivalent_gap DESC, customer_state;

-- 5. Sensitivity to the selected benchmark is not predicted delay prevention.
SELECT
    target_percent,
    eligible_deliveries,
    late_orders,
    late_rate,
    order_equivalent_gap
FROM operations_portfolio_targets
ORDER BY target_percent;

-- 6. Inspect the same SP filter used in the saved native report demonstration.
SELECT
    customer_state,
    delivered_orders,
    merchandise_cents / 100 AS merchandise_sales,
    aov_cents / 100 AS average_order_value,
    late_rate
FROM operations_state_summary
WHERE customer_state = 'SP';

-- 7. Basket size is item count per order, not distinct product count.
SELECT
    basket_band,
    delivered_orders,
    items,
    merchandise_cents / 100 AS merchandise_sales,
    aov_cents / 100 AS average_order_value,
    eligible_deliveries,
    late_rate
FROM operations_basket_summary
ORDER BY basket_band_sort;

-- 8. Compare the median and tail of elapsed delivery time by destination.
SELECT
    p.customer_state,
    p.eligible_deliveries,
    p.p50_delivery_seconds / 86400.0 AS p50_delivery_days,
    p.p90_delivery_seconds / 86400.0 AS p90_delivery_days,
    p.p95_delivery_seconds / 86400.0 AS p95_delivery_days,
    s.average_delivery_days,
    i.late_rate,
    i.late_rate_low95,
    i.late_rate_high95
FROM operations_delivery_percentiles AS p
JOIN operations_state_summary AS s ON s.customer_state = p.customer_state
JOIN operations_state_intervals AS i ON i.customer_state = p.customer_state
WHERE p.eligible_deliveries >= 100
ORDER BY p.p90_delivery_seconds DESC, p.customer_state;

-- 9. Trace missing-date exceptions back to source order IDs; retain their sales.
SELECT
    order_id,
    purchase_date,
    customer_state,
    merchandise_cents / 100 AS merchandise_value,
    item_count,
    delivery_outcome
FROM operations_order_mart
WHERE delivery_eligible = 0
ORDER BY purchase_date, order_id;

-- 10. Export this SELECT as CSV for a SQL-prepared Power BI data source.
-- No change is made to the existing committed CSV or PBIX.
SELECT
    order_id, purchase_date, purchase_year, purchase_month, customer_state,
    item_count, merchandise_cents, delivery_eligible, late_order,
    eligible_delivery_seconds, delivery_outcome, basket_band
FROM operations_powerbi_export
ORDER BY purchase_date, order_id;

-- 11. A nonempty result means a source or transformation contract failed.
SELECT check_name, difference FROM operations_failed_contracts ORDER BY check_name;
