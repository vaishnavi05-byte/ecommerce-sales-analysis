-- Test fixture only. Use a NEW EMPTY database and the committed delivered-order
-- export in fixture/dashboard_orders.csv. Raw Olist tables are not recreated.
CREATE TABLE dashboard_orders (
    order_id VARCHAR(32) PRIMARY KEY,
    purchase_date DATE NOT NULL,
    purchase_year INT NOT NULL,
    purchase_month CHAR(7) NOT NULL,
    customer_state CHAR(2) NOT NULL,
    order_count INT NOT NULL,
    item_count INT NOT NULL,
    merchandise_value DECIMAL(18, 2) NOT NULL,
    delivery_eligible INT NOT NULL,
    late_order INT NOT NULL,
    eligible_delivery_seconds BIGINT NOT NULL,
    INDEX state_month_lookup (customer_state, purchase_month)
);
LOAD DATA LOCAL INFILE 'fixture/dashboard_orders.csv' INTO TABLE dashboard_orders
CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(order_id, purchase_date, purchase_year, purchase_month, customer_state,
 order_count, item_count, merchandise_value, delivery_eligible, late_order, @seconds)
SET eligible_delivery_seconds = TRIM(TRAILING '\r' FROM @seconds);
