--- Change Over Time ---
SELECT
    MONTH (order_date) as order_month,
    YEAR (order_date) as order_year,
    SUM(sales_amount) as total_sales,
    COUNT(DISTINCT customer_key) as total_customers,
    SUM(quantity) as total_quantity
FROM
    gold.fact_sales
WHERE
    order_date IS NOT NULL
GROUP BY
    YEAR (order_date),
    MONTH (order_date)
ORDER BY
    YEAR (order_date),
    MONTH (order_date);

---------------------------------------------------------------------
--- Cumulative Analysis ---
-- Calculate the total sales per month 
-- and the running total of sales over time
SELECT
    order_month,
    total_sales,
    SUM(total_sales) over (
        PARTITION BY
            order_month
        ORDER by
            order_month
    ) as running_total_sales,
    AVG(avg_price) over (
        ORDER by
            order_month
    ) as moving_average_price
FROM
    (
        SELECT
            DATETRUNC (month, order_date) AS order_month,
            SUM(sales_amount) AS total_sales,
            AVG(price) AS avg_price
        From
            gold.fact_sales
        WHERE
            order_date IS NOT NULL
        GROUP BY
            DATETRUNC (month, order_date)
    ) t;

--------------------------------------------------------------------------
------ Performance Analysis ---
/*Analyze the yearly performance of products by comparing their sales to both
the average sales performance of the products and the previous year's sales
 */
WITH
    yearly_product_sale AS (
        SELECT
            YEAR (f.order_date) AS order_year,
            p.product_name,
            SUM(f.sales_amount) as current_sales
        FROM
            gold.fact_sales f
            LEFT JOIN gold.dim_products p ON f.product_key = p.product_key
        WHERE
            f.order_date IS NOT NULL
        GROUP BY
            YEAR (f.order_date),
            p.product_name
    )
SELECT
    order_year,
    product_name,
    current_sales,
    AVG(current_sales) OVER (
        PARTITION BY
            product_name
    ) AS avg_sales,
    current_sales - AVG(current_sales) OVER (
        PARTITION BY
            product_name
    ) AS diff_avg,
    CASE
        WHEN current_sales > AVG(current_sales) OVER (
            PARTITION BY
                product_name
        ) THEN 'Above Average'
        WHEN current_sales = AVG(current_sales) OVER (
            PARTITION BY
                product_name
        ) THEN 'Average'
        ELSE 'Below Average'
    END AS avg_change,
    LAG (current_sales) OVER (
        PARTITION BY
            product_name
        ORDER BY
            order_year ASC
    ) AS previous_year_sales,
    current_sales - LAG (current_sales) OVER (
        PARTITION BY
            product_name
        ORDER BY
            order_year ASC
    ) AS diff_previous_year,
    CASE
        WHEN current_sales > LAG (current_sales) OVER (
            PARTITION BY
                product_name
            ORDER BY
                order_year ASC
        ) THEN 'Increased'
        WHEN current_sales = LAG (current_sales) OVER (
            PARTITION BY
                product_name
            ORDER BY
                order_year ASC
        ) THEN 'No Change'
        ELSE 'Decreased'
    END AS previous_year_change
FROM
    yearly_product_sale
ORDER BY
    product_name,
    order_year;

---------------------------------------------------------------------------
--- Part To Whole Analysis ---
-- Which categories contribute the most to total sales?
WITH
    category_sales AS (
        SELECT
            category,
            SUM(sales_amount) AS total_sales
        FROM
            gold.fact_sales f
            LEFT JOIN gold.dim_products p ON f.product_key = p.product_key
        GROUP BY
            category
    )
SELECT
    category,
    total_sales,
    SUM(total_sales) OVER () AS overall_sales,
    CONCAT (
        ROUND(
            (
                CAST(total_sales AS FLOAT) / SUM(total_sales) OVER ()
            ) * 100,
            2
        ),
        '%'
    ) AS sales_percentage
FROM
    category_sales
ORDER BY
    total_sales DESC;

---------------------------------------------------------------------------
--- Data Segmentation ---
/* Segment products into cost ranges and count how many products fall into each segment*/
WITH
    product_segments AS (
        SELECT
            product_key,
            product_name,
            cost,
            CASE
                WHEN cost < 100 THEN 'Below 100'
                WHEN cost >= 100
                AND cost < 500 THEN '100-500'
                WHEN cost >= 500
                AND cost < 1000 THEN '500-1000'
                ELSE 'Above 1000'
            END AS cost_range
        FROM
            gold.dim_products
    )
SELECT
    cost_range,
    COUNT(product_key) AS total_products
FROM
    product_segments
GROUP BY
    cost_range
ORDER BY
    total_products DESC;

---------------------------------------------------------------------------
/* Group customers by their segments based on their spending behavior:
- VIP: Customers with at least 12 months of history and spending more than $5,000.
- Regular: Customers with at least 12 months of history but spending $5,000 or less.
- New: Customers with a lifespan of less than 12 months.
And find the total number of customers by each group
 */
WITH
    customer_spending AS (
        SELECT
            c.customer_key,
            c.create_date,
            SUM(sales_amount) as total_spending,
            MIN(order_date) as first_order,
            MAX(order_date) AS last_order,
            DATEDIFF (month, MIN(order_date), MAX(order_date)) AS lifespan
        FROM
            gold.fact_sales f
            LEFT JOIN gold.dim_customers c ON f.customer_key = c.customer_key
        GROUP BY
            c.customer_key,
            c.create_date
    )
SELECT
    customer_segment,
    COUNT(customer_key) AS total_customers
FROM
    (
        SELECT
            customer_key, -- Use customer_key directly from the CTE
            CASE
                WHEN lifespan >= 12
                AND total_spending > 5000 THEN 'VIP'
                WHEN lifespan >= 12
                AND total_spending <= 5000 THEN 'Regular'
                WHEN lifespan < 12 THEN 'New'
            END AS customer_segment
        FROM
            customer_spending
    ) t
GROUP BY
    customer_segment
ORDER BY
    total_customers DESC;

