-- Apply after 23_create_dashboard_view.sql, with ecommerce_analysis selected.
-- These SQL views read the same delivered-order snapshot as the saved reports.
-- They do not change the original dashboard_orders view or its source tables.
CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_order_mart AS
SELECT
    order_id,
    purchase_date,
    purchase_year,
    purchase_month,
    customer_state,
    item_count,
    CAST(ROUND(merchandise_value * 100, 0) AS SIGNED) AS merchandise_cents,
    delivery_eligible,
    late_order,
    eligible_delivery_seconds,
    CASE
        WHEN delivery_eligible = 0 THEN 'Missing actual date'
        WHEN late_order = 1 THEN 'Late'
        ELSE 'On time'
    END AS delivery_outcome,
    CASE
        WHEN item_count = 1 THEN '1 item'
        WHEN item_count = 2 THEN '2 items'
        WHEN item_count <= 4 THEN '3-4 items'
        ELSE '5+ items'
    END AS basket_band,
    CASE
        WHEN item_count = 1 THEN 1
        WHEN item_count = 2 THEN 2
        WHEN item_count <= 4 THEN 3
        ELSE 4
    END AS basket_band_sort,
    CASE WHEN delivery_eligible = 1 THEN eligible_delivery_seconds / 86400.0 END AS elapsed_delivery_days
FROM dashboard_orders;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_snapshot AS
SELECT
    COUNT(*) AS delivered_orders,
    COUNT(DISTINCT order_id) AS unique_orders,
    MIN(purchase_date) AS first_purchase_date,
    MAX(purchase_date) AS last_purchase_date,
    SUM(item_count) AS items,
    SUM(merchandise_cents) AS merchandise_cents,
    SUM(delivery_eligible) AS eligible_deliveries,
    SUM(late_order) AS late_orders,
    COUNT(*) - SUM(delivery_eligible) AS missing_actual_dates,
    SUM(late_order) / NULLIF(SUM(delivery_eligible), 0) AS late_rate,
    SUM(merchandise_cents) / NULLIF(COUNT(*), 0) AS aov_cents,
    SUM(item_count) / NULLIF(COUNT(*), 0) AS items_per_order,
    SUM(eligible_delivery_seconds) AS eligible_delivery_seconds,
    SUM(eligible_delivery_seconds) / NULLIF(SUM(delivery_eligible) * 86400.0, 0) AS average_delivery_days
FROM operations_order_mart;

-- This export contract matches the twelve columns imported by Power BI.
-- Order count is omitted because every source row is already one order.
CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_powerbi_export AS
SELECT
    order_id,
    purchase_date,
    purchase_year,
    purchase_month,
    customer_state,
    item_count,
    merchandise_cents,
    delivery_eligible,
    late_order,
    eligible_delivery_seconds,
    delivery_outcome,
    basket_band
FROM operations_order_mart;
