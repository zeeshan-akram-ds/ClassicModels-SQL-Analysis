-- 5-BUSINESS QUESTION:
-- How is the company’s revenue changing month over month?
-- Calculate total revenue for each month and determine the percentage
-- growth or decline compared to the previous month.

-- BUSINESS VALUE:
-- Helps leadership track business momentum, detect seasonality patterns,
-- and quickly identify sudden drops or surges in revenue performance.
-- This type of analysis is commonly used in executive KPI dashboards.

-- ANALYTICAL APPROACH:
-- 1. Use a CTE to calculate total monthly revenue by extracting
--    the Year and Month from the orderDate.
-- 2. Apply the LAG() window function to retrieve the previous
--    month's revenue.
-- 3. Calculate Month-over-Month (MoM) Growth Percentage using:
--    (Current Revenue - Previous Revenue) / Previous Revenue.

WITH MonthlyRevenue AS (
    SELECT 
        YEAR(o.orderDate) AS r_year,
        MONTH(o.orderDate) AS r_month,
        MONTHNAME(o.orderDate) AS r_month_name,
        SUM(od.priceEach * od.quantityOrdered) AS current_revenue
    FROM orders o
    JOIN orderdetails od
        ON o.orderNumber = od.orderNumber
    GROUP BY YEAR(o.orderDate), MONTH(o.orderDate), MONTHNAME(o.orderDate)
),

RevenueWithLag AS (
    SELECT
        r_year,
        r_month,
        r_month_name,
        current_revenue,
        LAG(current_revenue) OVER (ORDER BY r_year, r_month) AS previous_revenue
    FROM MonthlyRevenue
)

SELECT
    r_year,
    r_month,
    r_month_name,
    current_revenue,
    previous_revenue,
    (current_revenue - previous_revenue) /
    NULLIF(previous_revenue, 0) * 100 AS mom_growth_pct
FROM RevenueWithLag;

-- 6-BUSINESS QUESTION:
-- Which are the Top 2 best-selling products within each product line
-- based on total revenue?

-- BUSINESS VALUE:
-- Identifies the strongest products inside each category. This prevents
-- dominant categories (e.g., Classic Cars) from overshadowing high-performing
-- products in smaller categories such as Trains or Ships.

-- ANALYTICAL APPROACH:
-- 1. Calculate total revenue for each product by multiplying
--    quantityOrdered by priceEach.
-- 2. Use a CTE to aggregate revenue per product and include the productLine.
-- 3. Apply the DENSE_RANK() window function partitioned by productLine
--    and ordered by revenue in descending order.
-- 4. Select products where the rank is less than or equal to 2 to
--    retrieve the Top 2 products in each category.

WITH product_revenue_cte AS (
    SELECT 
        p.productLine,
        p.productCode,
        p.productName,
        SUM(od.quantityOrdered * od.priceEach) AS revenue,
        DENSE_RANK() OVER (
            PARTITION BY p.productLine
            ORDER BY SUM(od.quantityOrdered * od.priceEach) DESC
        ) AS product_rank
    FROM products p
    JOIN orderdetails od
        ON p.productCode = od.productCode
    GROUP BY p.productLine, p.productCode, p.productName
)

SELECT
    productLine,
    productCode,
    productName,
    revenue,
    product_rank
FROM product_revenue_cte
WHERE product_rank <= 2
ORDER BY productLine, product_rank;


-- 7-BUSINESS QUESTION:
-- How can customers be segmented based on their total historical spending?
-- Classify customers into three tiers: VIP (>$100k), Loyal ($50k–$100k),
-- and Standard (<$50k).

-- BUSINESS VALUE:
-- Enables targeted marketing campaigns by identifying high-value
-- customers for premium engagement while allocating lower-cost
-- campaigns to standard customers.

-- ANALYTICAL APPROACH:
-- 1. Calculate total lifetime spending for each customer by joining
--    customers → orders → orderdetails.
-- 2. Wrap the spending calculation inside a CTE.
-- 3. In the main query, apply a CASE WHEN statement to classify
--    customers into VIP, Loyal, or Standard segments.

WITH customers_total_spend AS (
    SELECT
        c.customerNumber,
        c.customerName,
        SUM(od.quantityOrdered * od.priceEach) AS total_spend
    FROM customers c
    JOIN orders o
        ON c.customerNumber = o.customerNumber
    JOIN orderdetails od
        ON o.orderNumber = od.orderNumber
    GROUP BY c.customerNumber, c.customerName
)

SELECT
    customerNumber,
    customerName,
    total_spend,
    CASE
        WHEN total_spend > 100000 THEN 'VIP'
        WHEN total_spend BETWEEN 50000 AND 100000 THEN 'Loyal'
        ELSE 'Standard'
    END AS customer_segment
FROM customers_total_spend
ORDER BY total_spend DESC;