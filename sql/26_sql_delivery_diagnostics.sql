-- These grids reproduce the existing report's disconnected control options.
CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_benchmarks AS
SELECT 0 AS target_percent UNION ALL SELECT 2 UNION ALL SELECT 5
UNION ALL SELECT 7 UNION ALL SELECT 10 UNION ALL SELECT 15 UNION ALL SELECT 20;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_sample_thresholds AS
SELECT 25 AS minimum_eligible_orders UNION ALL SELECT 100
UNION ALL SELECT 500 UNION ALL SELECT 1000;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_state_targets AS
SELECT
    s.customer_state,
    s.delivered_orders,
    s.eligible_deliveries,
    s.late_orders,
    s.late_rate,
    b.target_percent,
    n.minimum_eligible_orders,
    CASE WHEN s.eligible_deliveries >= n.minimum_eligible_orders THEN 1 ELSE 0 END AS sample_qualified,
    CASE WHEN s.eligible_deliveries >= n.minimum_eligible_orders THEN s.late_rate END AS sample_qualified_late_rate,
    b.target_percent / 100.0 AS target_late_rate,
    s.late_rate - b.target_percent / 100.0 AS late_rate_gap,
    GREATEST(0, s.late_orders - s.eligible_deliveries * b.target_percent / 100.0) AS order_equivalent_gap
FROM operations_state_summary AS s
CROSS JOIN operations_benchmarks AS b
CROSS JOIN operations_sample_thresholds AS n;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_portfolio_targets AS
SELECT
    s.delivered_orders,
    s.eligible_deliveries,
    s.late_orders,
    s.late_rate,
    b.target_percent,
    b.target_percent / 100.0 AS target_late_rate,
    s.late_rate - b.target_percent / 100.0 AS late_rate_gap,
    GREATEST(0, s.late_orders - s.eligible_deliveries * b.target_percent / 100.0) AS order_equivalent_gap
FROM operations_snapshot AS s
CROSS JOIN operations_benchmarks AS b;

-- Wilson intervals express descriptive rate uncertainty. They do not establish
-- that changing any particular operational process will reduce late deliveries.
CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_state_intervals AS
WITH rates AS (
    SELECT s.*, CAST(s.late_orders AS DECIMAL(28, 12)) / NULLIF(s.eligible_deliveries, 0) AS precise_late_rate,
           1.959963984540054 AS z
    FROM operations_state_summary AS s
), intervals AS (
    SELECT
        r.*,
        (precise_late_rate + z * z / (2 * NULLIF(eligible_deliveries, 0))) /
            (1 + z * z / NULLIF(eligible_deliveries, 0)) AS wilson_center,
        z * SQRT(
            precise_late_rate * (1 - precise_late_rate) / NULLIF(eligible_deliveries, 0) +
            z * z / (4 * NULLIF(eligible_deliveries * eligible_deliveries, 0))
        ) / (1 + z * z / NULLIF(eligible_deliveries, 0)) AS wilson_radius
    FROM rates AS r
)
SELECT
    customer_state,
    eligible_deliveries,
    late_orders,
    precise_late_rate AS late_rate,
    CASE WHEN eligible_deliveries > 0 THEN GREATEST(0, wilson_center - wilson_radius) END AS late_rate_low95,
    CASE WHEN eligible_deliveries > 0 THEN LEAST(1, wilson_center + wilson_radius) END AS late_rate_high95
FROM intervals;

-- MySQL has no PERCENTILE_CONT aggregate. Nearest-rank percentiles below use
-- stable order_id tie breaking and eligible observations only.
CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_delivery_percentiles AS
WITH ranked AS (
    SELECT
        customer_state,
        order_id,
        eligible_delivery_seconds,
        ROW_NUMBER() OVER (
            PARTITION BY customer_state ORDER BY eligible_delivery_seconds, order_id
        ) AS duration_rank,
        COUNT(*) OVER (PARTITION BY customer_state) AS eligible_deliveries
    FROM operations_order_mart
    WHERE delivery_eligible = 1
)
SELECT
    customer_state,
    MAX(eligible_deliveries) AS eligible_deliveries,
    MAX(CASE WHEN duration_rank = CEILING(eligible_deliveries * 0.50)
        THEN eligible_delivery_seconds END) AS p50_delivery_seconds,
    MAX(CASE WHEN duration_rank = CEILING(eligible_deliveries * 0.90)
        THEN eligible_delivery_seconds END) AS p90_delivery_seconds,
    MAX(CASE WHEN duration_rank = CEILING(eligible_deliveries * 0.95)
        THEN eligible_delivery_seconds END) AS p95_delivery_seconds,
    MIN(eligible_delivery_seconds) AS minimum_delivery_seconds,
    MAX(eligible_delivery_seconds) AS maximum_delivery_seconds
FROM ranked
GROUP BY customer_state;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_state_month AS
SELECT
    purchase_month,
    customer_state,
    COUNT(*) AS delivered_orders,
    SUM(merchandise_cents) AS merchandise_cents,
    SUM(delivery_eligible) AS eligible_deliveries,
    SUM(late_order) AS late_orders,
    SUM(late_order) / NULLIF(SUM(delivery_eligible), 0) AS late_rate,
    SUM(eligible_delivery_seconds) / NULLIF(SUM(delivery_eligible) * 86400.0, 0) AS average_delivery_days
FROM operations_order_mart
GROUP BY purchase_month, customer_state;
