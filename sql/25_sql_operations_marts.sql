CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_state_summary AS
SELECT
    customer_state,
    COUNT(*) AS delivered_orders,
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
FROM operations_order_mart
GROUP BY customer_state;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_basket_summary AS
SELECT
    basket_band,
    basket_band_sort,
    COUNT(*) AS delivered_orders,
    SUM(item_count) AS items,
    SUM(merchandise_cents) AS merchandise_cents,
    SUM(delivery_eligible) AS eligible_deliveries,
    SUM(late_order) AS late_orders,
    COUNT(*) - SUM(delivery_eligible) AS missing_actual_dates,
    SUM(late_order) / NULLIF(SUM(delivery_eligible), 0) AS late_rate,
    SUM(merchandise_cents) / NULLIF(COUNT(*), 0) AS aov_cents,
    SUM(eligible_delivery_seconds) / NULLIF(SUM(delivery_eligible) * 86400.0, 0) AS average_delivery_days
FROM operations_order_mart
GROUP BY basket_band, basket_band_sort;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_outcome_summary AS
SELECT
    delivery_outcome,
    COUNT(*) AS delivered_orders,
    SUM(item_count) AS items,
    SUM(merchandise_cents) AS merchandise_cents,
    SUM(delivery_eligible) AS eligible_deliveries,
    SUM(late_order) AS late_orders,
    SUM(merchandise_cents) / NULLIF(COUNT(*), 0) AS aov_cents,
    SUM(eligible_delivery_seconds) / NULLIF(SUM(delivery_eligible) * 86400.0, 0) AS average_delivery_days
FROM operations_order_mart
GROUP BY delivery_outcome;

-- A complete month spine makes a missing purchase month explicit. The observed
-- first/last months are labelled partial rather than treated as growth peers.
CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_calendar_months AS
WITH RECURSIVE bounds AS (
    SELECT
        CAST(DATE_FORMAT(MIN(purchase_date), '%Y-%m-01') AS DATE) AS first_month,
        CAST(DATE_FORMAT(MAX(purchase_date), '%Y-%m-01') AS DATE) AS last_month,
        MIN(purchase_date) AS first_observed_date,
        MAX(purchase_date) AS last_observed_date
    FROM operations_order_mart
), months AS (
    SELECT first_month AS month_start FROM bounds
    UNION ALL
    SELECT DATE_ADD(m.month_start, INTERVAL 1 MONTH)
    FROM months AS m CROSS JOIN bounds AS b
    WHERE m.month_start < b.last_month
)
SELECT
    m.month_start,
    DATE_FORMAT(m.month_start, '%Y-%m') AS purchase_month,
    CASE
        WHEN m.month_start = b.first_month AND b.first_observed_date > m.month_start THEN 1
        WHEN m.month_start = b.last_month AND b.last_observed_date < LAST_DAY(m.month_start) THEN 1
        ELSE 0
    END AS partial_boundary_month
FROM months AS m CROSS JOIN bounds AS b;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_monthly_summary AS
WITH monthly AS (
    SELECT
        purchase_month,
        COUNT(*) AS delivered_orders,
        SUM(item_count) AS items,
        SUM(merchandise_cents) AS merchandise_cents,
        SUM(delivery_eligible) AS eligible_deliveries,
        SUM(late_order) AS late_orders,
        SUM(eligible_delivery_seconds) AS eligible_delivery_seconds
    FROM operations_order_mart
    GROUP BY purchase_month
)
SELECT
    c.month_start,
    c.purchase_month,
    c.partial_boundary_month,
    COALESCE(m.delivered_orders, 0) AS delivered_orders,
    COALESCE(m.items, 0) AS items,
    COALESCE(m.merchandise_cents, 0) AS merchandise_cents,
    COALESCE(m.eligible_deliveries, 0) AS eligible_deliveries,
    COALESCE(m.late_orders, 0) AS late_orders,
    COALESCE(m.eligible_delivery_seconds, 0) AS eligible_delivery_seconds,
    m.late_orders / NULLIF(m.eligible_deliveries, 0) AS late_rate,
    m.merchandise_cents / NULLIF(m.delivered_orders, 0) AS aov_cents,
    m.eligible_delivery_seconds / NULLIF(m.eligible_deliveries * 86400.0, 0) AS average_delivery_days
FROM operations_calendar_months AS c
LEFT JOIN monthly AS m ON m.purchase_month = c.purchase_month;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_monthly_changes AS
WITH previous_month AS (
    SELECT
        m.*,
        LAG(merchandise_cents) OVER (ORDER BY month_start) AS previous_sales_cents,
        LAG(partial_boundary_month) OVER (ORDER BY month_start) AS previous_partial_boundary
    FROM operations_monthly_summary AS m
)
SELECT
    p.*,
    CASE
        WHEN partial_boundary_month = 0 AND previous_partial_boundary = 0 THEN
            (merchandise_cents - previous_sales_cents) / NULLIF(previous_sales_cents, 0)
    END AS comparable_month_growth_rate
FROM previous_month AS p;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_state_concentration AS
SELECT
    s.*,
    DENSE_RANK() OVER (ORDER BY merchandise_cents DESC) AS sales_rank,
    ROW_NUMBER() OVER (ORDER BY merchandise_cents DESC, customer_state) AS deterministic_sales_position,
    merchandise_cents / NULLIF(SUM(merchandise_cents) OVER (), 0) AS sales_share,
    SUM(merchandise_cents) OVER (
        ORDER BY merchandise_cents DESC, customer_state ROWS UNBOUNDED PRECEDING
    ) / NULLIF(SUM(merchandise_cents) OVER (), 0) AS cumulative_sales_share
FROM operations_state_summary AS s;
