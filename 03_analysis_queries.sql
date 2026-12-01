-- E-commerce Sales Analysis | MySQL 8.0+
USE ecommerce_analytics;

-- Q1. Data quality: confirm expected row counts.
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items;

-- Q2. Order status distribution.
SELECT status, COUNT(*) AS orders_count
FROM orders
GROUP BY status
ORDER BY orders_count DESC, status;

-- Q3. Monthly gross sales and net sales from DELIVERED orders only.
-- Line value = quantity * unit_price * (1 - discount_pct / 100).
WITH item_sales AS (
    SELECT o.order_id,
           DATE_FORMAT(o.order_date, '%Y-%m') AS sales_month,
           oi.quantity * oi.unit_price AS gross_line_sales,
           oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100) AS net_line_sales
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
)
SELECT sales_month,
       ROUND(SUM(gross_line_sales), 2) AS gross_sales,
       ROUND(SUM(net_line_sales), 2) AS net_sales
FROM item_sales
GROUP BY sales_month
ORDER BY sales_month;

-- Q4. Top 5 products by net sales from delivered orders.
SELECT p.product_id, p.product_name, p.category,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS net_sales,
       SUM(oi.quantity) AS units_sold
FROM products p
JOIN order_items oi ON oi.product_id = p.product_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY p.product_id, p.product_name, p.category
ORDER BY net_sales DESC
LIMIT 5;

-- Q5. Category performance.
SELECT p.category,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS net_sales,
       SUM(oi.quantity) AS units_sold,
       COUNT(DISTINCT o.order_id) AS orders_count
FROM products p
JOIN order_items oi ON oi.product_id = p.product_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY p.category
ORDER BY net_sales DESC;

-- Q6. Customer lifetime value proxy: total net spend on delivered orders.
SELECT c.customer_id, c.customer_name, c.city,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS lifetime_net_spend,
       COUNT(DISTINCT o.order_id) AS delivered_orders
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.customer_name, c.city
ORDER BY lifetime_net_spend DESC
LIMIT 10;

-- Q7. Average order value (AOV) for delivered orders.
WITH order_totals AS (
    SELECT o.order_id,
           SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)) AS order_net_total
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY o.order_id
)
SELECT COUNT(*) AS delivered_orders,
       ROUND(AVG(order_net_total), 2) AS average_order_value,
       ROUND(SUM(order_net_total), 2) AS total_net_sales
FROM order_totals;

-- Q8. Repeat customers: at least two delivered orders.
SELECT c.customer_id, c.customer_name,
       COUNT(DISTINCT o.order_id) AS delivered_orders,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS net_spend
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(DISTINCT o.order_id) >= 2
ORDER BY delivered_orders DESC, net_spend DESC;

-- Q9. Rank products within each category by net sales (window function).
WITH product_revenue AS (
    SELECT p.product_id, p.product_name, p.category,
           SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)) AS net_sales
    FROM products p
    JOIN order_items oi ON oi.product_id = p.product_id
    JOIN orders o ON o.order_id = oi.order_id
    WHERE o.status = 'Delivered'
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT product_id, product_name, category,
       ROUND(net_sales, 2) AS net_sales,
       DENSE_RANK() OVER (PARTITION BY category ORDER BY net_sales DESC) AS category_rank
FROM product_revenue
ORDER BY category, category_rank, product_id;

-- Q10. Payment method performance (delivered orders only).
SELECT o.payment_method,
       COUNT(DISTINCT o.order_id) AS delivered_orders,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS net_sales
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY o.payment_method
ORDER BY net_sales DESC;

-- Q11. Cancellation and return rate. Denominator = all orders.
SELECT COUNT(*) AS all_orders,
       SUM(status = 'Cancelled') AS cancelled_orders,
       SUM(status = 'Returned') AS returned_orders,
       ROUND(100.0 * SUM(status = 'Cancelled') / COUNT(*), 2) AS cancellation_rate_pct,
       ROUND(100.0 * SUM(status = 'Returned') / COUNT(*), 2) AS return_rate_pct
FROM orders;

-- Q12. Customers with no delivered orders (LEFT JOIN anti-join).
SELECT c.customer_id, c.customer_name, c.city
FROM customers c
LEFT JOIN orders o
  ON o.customer_id = c.customer_id
 AND o.status = 'Delivered'
WHERE o.order_id IS NULL
ORDER BY c.customer_id;

-- Q13. Sales contribution by city.
SELECT c.city,
       COUNT(DISTINCT o.order_id) AS delivered_orders,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS net_sales
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Delivered'
GROUP BY c.city
ORDER BY net_sales DESC;

-- Q14. Monthly net sales with month-over-month change (window function).
WITH monthly AS (
    SELECT DATE_FORMAT(o.order_date, '%Y-%m') AS sales_month,
           SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)) AS net_sales
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Delivered'
    GROUP BY DATE_FORMAT(o.order_date, '%Y-%m')
),
lagged AS (
    SELECT sales_month, net_sales,
           LAG(net_sales) OVER (ORDER BY sales_month) AS previous_month_sales
    FROM monthly
)
SELECT sales_month,
       ROUND(net_sales, 2) AS net_sales,
       ROUND(previous_month_sales, 2) AS previous_month_sales,
       ROUND(net_sales - previous_month_sales, 2) AS mom_change,
       ROUND(100 * (net_sales - previous_month_sales) / NULLIF(previous_month_sales, 0), 2) AS mom_change_pct
FROM lagged
ORDER BY sales_month;

-- Q15. Discount impact by product category.
SELECT p.category,
       ROUND(SUM(oi.quantity * oi.unit_price), 2) AS gross_sales,
       ROUND(SUM(oi.quantity * oi.unit_price * oi.discount_pct / 100), 2) AS discount_amount,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)), 2) AS net_sales,
       ROUND(100 * SUM(oi.quantity * oi.unit_price * oi.discount_pct / 100)
             / NULLIF(SUM(oi.quantity * oi.unit_price), 0), 2) AS weighted_discount_pct
FROM products p
JOIN order_items oi ON oi.product_id = p.product_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY p.category
ORDER BY net_sales DESC;
