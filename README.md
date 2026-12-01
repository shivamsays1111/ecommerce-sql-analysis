# E-commerce Sales Analysis (MySQL)

A GitHub-ready SQL portfolio project that analyzes e-commerce orders, products, customers, discounts, and sales performance using **MySQL 8.0+**. The dataset is synthetic and intentionally small so every result can be reproduced and explained in an interview.

## Business objective

Answer practical business questions that help an e-commerce team understand revenue, product performance, customer value, order outcomes, payment methods, and month-over-month trends.

## Tools and skills

- **Database:** MySQL 8.0+
- **Tools:** MySQL Workbench, Git, GitHub
- **SQL:** `JOIN`, `GROUP BY`, `HAVING`, `CASE`, CTEs, aggregate functions, date formatting, `LEFT JOIN`, `DENSE_RANK()`, `LAG()`, `NULLIF()`
- **Data modeling:** primary keys, foreign keys, normalized tables, basic indexes
- **Analytics:** net sales, average order value (AOV), repeat customers, category contribution, cancellation and return rates

## Repository structure

```text
ecommerce-sql-analysis/
├── README.md
├── data/
│   ├── customers.csv
│   ├── products.csv
│   ├── orders.csv
│   └── order_items.csv
├── sql/
│   ├── 01_schema.sql
│   ├── 02_load_data.sql
│   └── 03_analysis_queries.sql
└── outputs/
    ├── monthly_sales_expected.csv
    ├── category_performance_expected.csv
    ├── top_products_expected.csv
    └── top_customers_expected.csv
```

## Data model

- `customers` — one row per customer
- `products` — one row per product
- `orders` — one row per order, linked to a customer
- `order_items` — one row per product line within an order

Relationships: `customers 1 → many orders`; `orders 1 → many order_items`; `products 1 → many order_items`.

## Dataset

This project uses **synthetic sample data** (not real customer information):
- 8 customers
- 6 products
- 16 orders
- 29 order-item lines
- Order dates: January–June 2025
- Order statuses include Delivered, Cancelled, and Returned

Each order line includes quantity, unit price at the time of purchase, and discount percentage. The analysis counts **Delivered orders only** for sales metrics; cancelled and returned orders are excluded from recognized net sales in this simplified portfolio model. This is an explicit analytical assumption, not a universal accounting rule.

## Setup: run in MySQL Workbench

1. Install MySQL Server 8.0+ and open MySQL Workbench.
2. Clone or download this repository.
3. Open and execute `sql/01_schema.sql` to create the database and tables.
4. Import each CSV from the `data/` folder using **Table Data Import Wizard** in this order:
   1. `customers.csv` → `customers`
   2. `products.csv` → `products`
   3. `orders.csv` → `orders`
   4. `order_items.csv` → `order_items`
5. Open and execute `sql/03_analysis_queries.sql`.
6. Check row counts using Query 1. They should be customers **8**, products **6**, orders **16**, and order_items **29**.

`sql/02_load_data.sql` includes optional `LOAD DATA LOCAL INFILE` examples. CSV import paths and MySQL client settings vary by machine; the Workbench import wizard is the simpler beginner-friendly option.

## Business questions answered

| # | Business question | SQL concepts |
|---:|---|---|
| 1 | Do all four tables have the expected row counts? | `COUNT`, `UNION ALL` |
| 2 | How many orders are Delivered, Cancelled, or Returned? | `GROUP BY`, sorting |
| 3 | What are monthly gross and net sales? | CTE, date formatting, aggregation |
| 4 | Which five products generate the most net sales? | Multi-table joins, `LIMIT` |
| 5 | Which product category performs best? | Aggregation, distinct counts |
| 6 | Which customers have the highest delivered-order spend? | Joins, `SUM`, `COUNT DISTINCT` |
| 7 | What is average order value (AOV)? | CTE, `AVG` |
| 8 | Who are the repeat customers? | `HAVING` |
| 9 | How does each product rank within its category? | `DENSE_RANK()` |
| 10 | Which payment methods generate the most delivered sales? | Grouping, aggregation |
| 11 | What are cancellation and return rates? | Conditional aggregation |
| 12 | Which customers have no delivered orders? | `LEFT JOIN`, anti-join |
| 13 | Which cities contribute most net sales? | Joins, grouping |
| 14 | How does net sales change month over month? | `LAG()`, CTE |
| 15 | How much discount is applied by category? | Weighted discount calculation |

## Metric definitions

- **Gross sales:** `quantity × unit_price` across qualifying order lines, before discounts.
- **Net sales:** `quantity × unit_price × (1 − discount_pct / 100)` across Delivered orders.
- **AOV:** total net sales divided by the number of Delivered orders that have line items.
- **Cancellation rate:** cancelled orders ÷ all orders × 100.
- **Return rate:** returned orders ÷ all orders × 100.
- **Customer lifetime spend:** net sales from delivered orders for each customer within this dataset. It is a dataset-period proxy, not a forecast of future value.

## Expected results and sample insights

These are computed from the included CSVs. Re-run the SQL in MySQL to verify them.

- **Orders:** 16 total; 13 delivered, 2 cancelled, 1 returned.
- **Delivered net sales:** ₹35,445.85.
- **Average order value:** ₹2,726.60.
- **Cancellation rate:** 12.50%.
- **Return rate:** 6.25%.
- **Highest-sales category:** Electronics, with ₹22,558.65 in delivered net sales.
- **Top product by net sales:** USB-C Hub, with ₹8,365.35.
- **Monthly net sales:** the month-by-month query and CSV output make sales changes visible; interpret changes in the context of this small synthetic dataset rather than as market evidence.

See `outputs/` for expected-result CSVs for monthly sales, category performance, top products, and top customers.

## Example: core net-sales calculation

```sql
SELECT
    p.category,
    ROUND(
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100)),
        2
    ) AS net_sales
FROM products AS p
JOIN order_items AS oi ON oi.product_id = p.product_id
JOIN orders AS o ON o.order_id = oi.order_id
WHERE o.status = 'Delivered'
GROUP BY p.category
ORDER BY net_sales DESC;
```

Why this works:
1. Join line items to products and orders to attach category and order status.
2. Filter to Delivered orders before calculating sales.
3. Apply each line's discount.
4. Group by category and sort from highest to lowest net sales.

## Limitations and possible improvements

- The dataset is small and synthetic; results are for demonstrating SQL technique, not real-world conclusions.
- Returns are excluded entirely from sales instead of being modeled as a return/refund event linked to an original order.
- Shipping, tax, cost of goods sold, and profit are not modeled.
- The sample does not contain enough volume for robust seasonality or predictive modeling.

Next steps:
1. Add a returns table and refund amounts.
2. Add product cost to calculate gross profit and margin.
3. Connect query outputs to Power BI for an interactive sales dashboard.
4. Replace synthetic data with a licensed public dataset, document its source, and compare results.
5. Add screenshots of MySQL query outputs and a dashboard to the repository.

## How to describe this project on a resume

**E-commerce Sales Analysis | SQL, MySQL, Data Analytics**
- Designed a relational schema for customers, products, orders, and order-item transactions with primary and foreign key constraints.
- Wrote 15 analytical SQL queries using joins, CTEs, aggregations, and window functions to measure sales, AOV, repeat purchasing, discount impact, and order outcomes.
- Created reproducible synthetic datasets and documented business metrics, assumptions, expected outputs, and analytical limitations.

## Suggested GitHub repository description

> An end-to-end MySQL portfolio project analyzing e-commerce sales, product performance, customer spending, discounts, and order trends using joins, CTEs, and window functions.

## License and data note

The included CSVs are synthetic sample data created for this portfolio project. You may use and modify them for learning. If you replace them with third-party data, follow that dataset's license and attribution requirements.
