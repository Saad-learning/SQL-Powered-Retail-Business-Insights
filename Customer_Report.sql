/*-----------------------------------------------------------------------------
-------------------------------------------------------------------------------
------------------------ Customer Report --------------------------------------
-------------------------------------------------------------------------------
Purpose:
- This report consolidates key customer metrics and behaviors

Highlights:
1. Gathers essential fields such as names, ages and transaction details.
2. Segments customers into categories(VIP, Regular, New) and age groups.
3. Aggregates customer-level metrics
- Total Sales
- Total Orders
- Total Quantity Purchased
- Total Products
- Lifespan
4. Calculates valuable KPIs:
- recency (months since last order)
- average order value
- average monthly spend
-------------------------------------------------------------------------------
-----------------------------------------------------------------------------*/
CREATE VIEW gold.report_customer AS
WITH
    base_query AS
    /*------------------------------------------------------------------------------
    1) Base Query: Retrieves core columns from tables
    ------------------------------------------------------------------------------*/
    (
        SELECT
            f.order_number,
            f.order_date,
            f.sales_amount,
            f.quantity,
            f.product_key,
            c.customer_key,
            CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
            c.customer_number,
            DATEDIFF(YEAR, c.birthdate, GETDATE()) AS age
        FROM
            gold.fact_sales f
            LEFT JOIN gold.dim_customers c ON f.customer_key = c.customer_key
        WHERE
            order_date IS NOT NULL
    ),
    customer_aggregations AS
    /*------------------------------------------------------------------------------
    2) Customer Segmentation: Summarizes key metrics at the customer level
    -------------------------------------------------------------------------------*/
    (
        SELECT
            customer_key,
            customer_name,
            customer_number,
            age,
            COUNT(DISTINCT order_number) AS total_orders,
            SUM(sales_amount) AS total_sales,
            SUM(quantity) AS total_quantity,
            COUNT(DISTINCT product_key) AS total_products,
            MAX(order_date) AS last_order_date,
            DATEDIFF(month, MIN(order_date), MAX(order_date)) AS lifespan
        FROM
            base_query
        GROUP BY
            customer_key,
            customer_name,
            customer_number,
            age
    )
SELECT
    customer_key,
    customer_name,
    customer_number,
    age,
    CASE
        WHEN age < 18 THEN 'Under 18'
        WHEN age >= 18 AND age < 30 THEN '18-29'
        WHEN age >= 30 AND age < 50 THEN '30-49'
        ELSE '50 and above'
    END AS age_group,
    CASE
        WHEN lifespan >= 12 AND total_sales > 5000 THEN 'VIP'
        WHEN lifespan >= 12 AND total_sales <= 5000 THEN 'Regular'
        WHEN lifespan < 12 THEN 'New'
    END AS customer_segment,
    last_order_date,
    DATEDIFF(month, last_order_date, GETDATE()) AS recency,
    total_orders,
    total_sales,
    total_quantity,
    total_products,
    lifespan,
    -- Calculate average order value (AOV)
    CASE
        WHEN total_orders = 0 THEN 0
        ELSE total_sales / total_orders
    END AS average_order_value,
    -- Calculate average monthly spend
    CASE
        WHEN lifespan = 0 THEN 0
        ELSE total_sales / lifespan
    END AS average_monthly_spend
FROM
    customer_aggregations;
;