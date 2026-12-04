CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_quality_checks AS
SELECT 'duplicate_order_id' AS check_name, COUNT(*) - COUNT(DISTINCT order_id) AS issue_count
FROM dashboard_orders
UNION ALL
SELECT 'missing_order_id', COUNT(*) FROM dashboard_orders WHERE order_id IS NULL OR TRIM(order_id) = ''
UNION ALL
SELECT 'invalid_purchase_date', COUNT(*) FROM dashboard_orders
WHERE purchase_date IS NULL OR purchase_year <> YEAR(purchase_date)
   OR purchase_month <> DATE_FORMAT(purchase_date, '%Y-%m')
UNION ALL
SELECT 'invalid_state_code', COUNT(*) FROM dashboard_orders
WHERE customer_state IS NULL OR customer_state NOT IN (
    'AC', 'AL', 'AM', 'AP', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MG', 'MS', 'MT',
    'PA', 'PB', 'PE', 'PI', 'PR', 'RJ', 'RN', 'RO', 'RR', 'RS', 'SC', 'SE', 'SP', 'TO'
)
UNION ALL
SELECT 'invalid_order_count', COUNT(*) FROM dashboard_orders WHERE order_count <> 1 OR order_count IS NULL
UNION ALL
SELECT 'invalid_item_count', COUNT(*) FROM dashboard_orders WHERE item_count < 1 OR item_count IS NULL
UNION ALL
SELECT 'invalid_merchandise_amount', COUNT(*) FROM dashboard_orders
WHERE merchandise_value < 0 OR merchandise_value IS NULL
   OR merchandise_value * 100 <> ROUND(merchandise_value * 100, 0)
UNION ALL
SELECT 'invalid_eligibility_flag', COUNT(*) FROM dashboard_orders
WHERE delivery_eligible IS NULL OR delivery_eligible NOT IN (0, 1)
UNION ALL
SELECT 'invalid_late_flag', COUNT(*) FROM dashboard_orders
WHERE late_order IS NULL OR late_order NOT IN (0, 1) OR late_order > delivery_eligible
UNION ALL
SELECT 'invalid_elapsed_seconds', COUNT(*) FROM dashboard_orders
WHERE eligible_delivery_seconds IS NULL OR eligible_delivery_seconds < 0
   OR (delivery_eligible = 0 AND eligible_delivery_seconds <> 0)
UNION ALL
SELECT 'export_mart_money_mismatch', COUNT(*)
FROM dashboard_orders AS s JOIN operations_order_mart AS m ON m.order_id = s.order_id
WHERE s.merchandise_value * 100 <> m.merchandise_cents
UNION ALL
SELECT 'export_mart_basket_mismatch', COUNT(*) FROM operations_order_mart
WHERE basket_band <> CASE
    WHEN item_count = 1 THEN '1 item' WHEN item_count = 2 THEN '2 items'
    WHEN item_count <= 4 THEN '3-4 items' ELSE '5+ items' END
UNION ALL
SELECT 'export_mart_outcome_mismatch', COUNT(*) FROM operations_order_mart
WHERE delivery_outcome <> CASE
    WHEN delivery_eligible = 0 THEN 'Missing actual date'
    WHEN late_order = 1 THEN 'Late' ELSE 'On time' END;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_reconciliation AS
SELECT
    'source_to_mart_orders' AS check_name,
    CAST((SELECT COUNT(*) FROM dashboard_orders) AS DECIMAL(24, 4)) AS source_value,
    CAST((SELECT COUNT(*) FROM operations_order_mart) AS DECIMAL(24, 4)) AS analytic_value
UNION ALL
SELECT 'source_to_export_orders', COUNT(*), (SELECT COUNT(*) FROM operations_powerbi_export)
FROM dashboard_orders
UNION ALL
SELECT 'source_to_export_money', SUM(merchandise_value) * 100,
       (SELECT SUM(merchandise_cents) FROM operations_powerbi_export)
FROM dashboard_orders
UNION ALL
SELECT 'state_order_partition', COUNT(*), (SELECT SUM(delivered_orders) FROM operations_state_summary)
FROM dashboard_orders
UNION ALL
SELECT 'state_sales_partition', SUM(merchandise_value) * 100,
       (SELECT SUM(merchandise_cents) FROM operations_state_summary)
FROM dashboard_orders
UNION ALL
SELECT 'state_eligible_partition', SUM(delivery_eligible),
       (SELECT SUM(eligible_deliveries) FROM operations_state_summary)
FROM dashboard_orders
UNION ALL
SELECT 'state_late_partition', SUM(late_order), (SELECT SUM(late_orders) FROM operations_state_summary)
FROM dashboard_orders
UNION ALL
SELECT 'monthly_order_partition', COUNT(*), (SELECT SUM(delivered_orders) FROM operations_monthly_summary)
FROM dashboard_orders
UNION ALL
SELECT 'monthly_sales_partition', SUM(merchandise_value) * 100,
       (SELECT SUM(merchandise_cents) FROM operations_monthly_summary)
FROM dashboard_orders
UNION ALL
SELECT 'basket_order_partition', COUNT(*), (SELECT SUM(delivered_orders) FROM operations_basket_summary)
FROM dashboard_orders
UNION ALL
SELECT 'basket_item_partition', SUM(item_count), (SELECT SUM(items) FROM operations_basket_summary)
FROM dashboard_orders
UNION ALL
SELECT 'outcome_order_partition', COUNT(*), (SELECT SUM(delivered_orders) FROM operations_outcome_summary)
FROM dashboard_orders
UNION ALL
SELECT 'outcome_late_partition', SUM(late_order), (SELECT SUM(late_orders) FROM operations_outcome_summary)
FROM dashboard_orders;

CREATE OR REPLACE SQL SECURITY INVOKER VIEW operations_failed_contracts AS
SELECT check_name, CAST(issue_count AS DECIMAL(24, 4)) AS difference
FROM operations_quality_checks
WHERE issue_count <> 0 OR issue_count IS NULL
UNION ALL
SELECT check_name, analytic_value - source_value
FROM operations_reconciliation
WHERE NOT (source_value <=> analytic_value);
