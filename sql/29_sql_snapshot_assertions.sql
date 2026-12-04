-- Fixed contracts are specific to the committed delivered-order CSV snapshot.
-- Do not silently reuse the expected totals for a different dataset release.
DROP PROCEDURE IF EXISTS operations_assert_snapshot;
DELIMITER $$
CREATE PROCEDURE operations_assert_snapshot()
SQL SECURITY INVOKER
BEGIN
    IF EXISTS (SELECT 1 FROM operations_failed_contracts) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Olist source or SQL reconciliation contract failed';
    END IF;
    IF (SELECT delivered_orders FROM operations_snapshot) <> 96478 OR
       (SELECT unique_orders FROM operations_snapshot) <> 96478 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Expected 96478 unique delivered orders';
    END IF;
    IF (SELECT merchandise_cents FROM operations_snapshot) <> 1322149811 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Merchandise sales disagree with the audited SQL export';
    END IF;
    IF (SELECT items FROM operations_snapshot) <> 110197 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Delivered item count mismatch';
    END IF;
    IF (SELECT eligible_deliveries FROM operations_snapshot) <> 96470 OR
       (SELECT late_orders FROM operations_snapshot) <> 6534 OR
       (SELECT missing_actual_dates FROM operations_snapshot) <> 8 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Delivery numerator, denominator or missing-date count mismatch';
    END IF;
    IF (SELECT COUNT(*) FROM operations_state_summary) <> 27 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Expected 27 destination states';
    END IF;
    IF (SELECT COUNT(*) FROM operations_powerbi_export) <> 96478 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'SQL-prepared dashboard export lost or duplicated orders';
    END IF;
    IF (SELECT delivered_orders FROM operations_state_summary WHERE customer_state = 'SP') <> 40501 OR
       (SELECT merchandise_cents FROM operations_state_summary WHERE customer_state = 'SP') <> 506763316 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'SP filter disagrees with the native report demonstration';
    END IF;
    IF ABS((SELECT order_equivalent_gap FROM operations_portfolio_targets WHERE target_percent = 5) - 1710.5) > 0.0001 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Default five-percent benchmark gap mismatch';
    END IF;
    IF (SELECT order_equivalent_gap FROM operations_portfolio_targets WHERE target_percent = 10) <> 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ten-percent benchmark should have zero positive gap';
    END IF;
    IF EXISTS (
        SELECT 1 FROM operations_state_intervals
        WHERE late_rate_low95 > late_rate OR late_rate_high95 < late_rate
           OR late_rate_low95 < 0 OR late_rate_high95 > 1
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Wilson interval boundary contract failed';
    END IF;
    IF EXISTS (
        SELECT 1 FROM operations_delivery_percentiles
        WHERE minimum_delivery_seconds > p50_delivery_seconds
           OR p50_delivery_seconds > p90_delivery_seconds
           OR p90_delivery_seconds > p95_delivery_seconds
           OR p95_delivery_seconds > maximum_delivery_seconds
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nearest-rank delivery percentile order failed';
    END IF;
END$$
DELIMITER ;
CALL operations_assert_snapshot();
