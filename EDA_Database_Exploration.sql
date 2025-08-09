--- EDA ---
------ Database Exploration ------
--- Explore All Objects in the Database
SELECT
    *
FROM
    INFORMATION_SCHEMA.TABLES;

--- Explore All Columns in the Database
SELECT
    *
FROM
    INFORMATION_SCHEMA.COLUMNS
WHERE
    TABLE_NAME = 'dim_customer';

---------------------------------------------------------------------------
------ Dimensions Exploration ------
--- Explore All Countries our customers are from
SELECT DISTINCT
    country
FROM
    gold.dim_customers;

--- Explore All Categories 'The major Divisions'
SELECT DISTINCT
    category,
    subcategory,
    product_name
FROM
    gold.dim_products
ORDER BY
    1,
    2,
    3;

-------------------------------------------------------------------------
--------- Data Exploration ---------
-- Find the date of the first and the last order
-- How many years of sales are available
SELECT
    MIN(order_date) AS first_order_date,
    MAX(order_date) AS last_order_date,
    DATEDIFF (year, MIN(order_date), MAX(order_date)) as order_range_years
FROM
    gold.fact_sales;

-- Find the youngest and oldest customers
SELECT
    MIN(birthdate) AS youngest_customer,
    DATEDIFF (YEAR, MIN(birthdate), GETDATE ()) as oldest_age,
    MAX(birthdate) AS oldest_customer,
    DATEDIFF (YEAR, MAX(birthdate), GETDATE ()) as youngest_age
FROM
    gold.dim_customers;

---------------------------------------------------------------------------
------ Measures Exploration ------
-- Find the total Sales
SELECT
    SUM(sales_amount) AS total_sales
FROM
    gold.fact_sales;

-- Find how many items are sold
SELECT
    SUM(quantity) as avg_price
FROM
    gold.fact_sales;

-- Find the average selling price
SELECT
    COUNT(DISTINCT order_number) as total_orders
FROM
    gold.fact_sales;

-- Find the total number of orders
SELECT
    COUNT(DISTINCT order_number) as total_order
FROM
    gold.fact_sales;

-- Find the total number of products
SELECT
    COUNT(DISTINCT product_name) as total_products
FROM
    gold.dim_products;

-- Find the total number of customers
SELECT
    COUNT(DISTINCT customer_key) as total_customers
FROM
    gold.dim_customers;

-- Find the total number of customers who have placed orders
SELECT
    COUNT(DISTINCT customer_key) as total_customers
FROM
    gold.fact_sales;

-- Generate a Report that shows all key metrics of the business
SELECT
    'Total Sales' as measure_name,
    SUM(sales_amount) AS measure_value
FROM
    gold.fact_sales
UNION ALL
SELECT
    'Total Quantity' as measure_name,
    SUM(quantity) as measure_value
FROM
    gold.fact_sales
UNION ALL
SELECT
    'Average Price' as measure_name,
    AVG(price) as measure_value
FROM
    gold.fact_sales
UNION ALL
SELECT
    'Total Orders' as measure_name,
    COUNT(DISTINCT order_number) as measure_value
FROM
    gold.fact_sales
UNION ALL
SELECT
    'Total Products' as measure_name,
    COUNT(DISTINCT product_name) as measure_value
FROM
    gold.dim_products
UNION ALL
SELECT
    'Total Customers' as measure_name,
    COUNT(DISTINCT customer_key) as measure_value
FROM
    gold.dim_customers
UNION ALL
SELECT
    'Total Customers with Orders' as measure_name,
    COUNT(DISTINCT customer_key) as measure_value
FROM
    gold.fact_sales;

----------------------------------------------------------------------------
------ Magnitude Analysis ------
-- Find the total sales by country
SELECT
    country,
    COUNT(customer_key) as total_customers
FROM
    gold.dim_customers
GROUP BY
    country
ORDER BY
    total_customers DESC;

-- Find the total sales by gender
SELECT
    gender,
    COUNT(customer_key) as total_customers
FROM
    gold.dim_customers
GROUP BY
    gender
ORDER BY
    total_customers DESC;

-- Find the total sales by category
SELECT
    category,
    COUNT(product_name) as total_products
FROM
    gold.dim_products
GROUP BY
    category
ORDER BY
    total_products DESC;

-- What is the average costs in each category?
SELECT
    category,
    AVG(cost) as avg_costs
FROM
    gold.dim_products
GROUP BY
    category
ORDER BY
    avg_costs DESC;

-- WHat is the total revenue generated for each category?
SELECT
    p.category,
    SUM(f.sales_amount) as total_revenue
FROM
    gold.fact_sales f
    left join gold.dim_products p ON p.product_key = f.product_key
GROUP BY
    p.category
ORDER BY
    total_revenue DESC;

-- What is the total revenue generated for each customer?
SELECT
    c.customer_key,
    c.first_name,
    c.last_name,
    SUM(f.sales_amount) as total_revenue
FROM
    gold.fact_sales f
    LEFT JOIN gold.dim_customers c ON f.customer_key = c.customer_key
GROUP BY
    c.customer_key,
    c.first_name,
    c.last_name
ORDER BY
    total_revenue DESC;

-- What is the distribution of sold items across countries?
SELECT
    c.country,
    SUM(f.quantity) as total_items_sold
FROM
    gold.fact_sales f
    LEFT JOIN gold.dim_customers c ON f.customer_key = c.customer_key
GROUP BY
    c.country
ORDER BY
    total_items_sold DESC;

------------------------------------------------------------------------------
------ Ranking Analysis ------

-- Which 5 products generate the highest revenue?
SELECT TOP 5
    p.product_name,
    SUM(f.sales_amount) as total_revenue
FROM
    gold.fact_sales f
LEFT JOIN
    gold.dim_products p 
ON
    f.product_key = p.product_key
GROUP BY
    p.product_name
ORDER BY
    total_revenue DESC
;
-- What are the 5 worst-performing products in terms of revenue?
SELECT TOP 5
    p.product_name,
    SUM(f.sales_amount) as total_revenue
FROM
    gold.fact_sales f
LEFT JOIN
    gold.dim_products p
ON
    f.product_key = p.product_key
GROUP BY
    p.product_name
ORDER BY
    total_revenue ASC;