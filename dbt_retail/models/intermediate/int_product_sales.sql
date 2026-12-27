-- =====================================================
-- Model: int_product_sales
-- Purpose: Calculate product-level sales performance
-- Grain: One record per product
-- Author: Rahul Sakore
-- =====================================================

WITH products AS (

    SELECT
        product_id,
        product_name,
        product_category,
        catalog_price

    FROM {{ ref('stg_products') }}

),

order_details AS (

    SELECT *
    FROM {{ ref('int_order_details') }}

),
aggregated_sales AS (

    SELECT
        product_id,

        -- Order metrics
        COUNT(DISTINCT order_id) AS total_orders,

        COUNT(DISTINCT CASE
            WHEN is_delivered THEN order_id
        END) AS delivered_orders,

        -- Customer metrics
        COUNT(DISTINCT CASE
            WHEN is_delivered THEN customer_id
        END) AS unique_customers,

        -- Quantity metrics
        SUM(quantity) AS total_units_ordered,

        SUM(CASE
            WHEN is_delivered THEN quantity
            ELSE 0
        END) AS units_sold,

        -- Financial metrics
        SUM(line_amount) AS total_order_value,

        SUM(CASE
            WHEN is_delivered THEN line_amount
            ELSE 0
        END) AS delivered_sales,

        SUM(CASE
            WHEN is_pending THEN line_amount
            ELSE 0
        END) AS pending_sales,

        SUM(CASE
            WHEN is_cancelled THEN line_amount
            ELSE 0
        END) AS cancelled_value,

        -- Price variance
        SUM(CASE
            WHEN is_delivered THEN total_price_variance
            ELSE 0
        END) AS delivered_price_variance,

        -- Transaction dates
        MIN(CASE
            WHEN is_delivered THEN order_date
        END) AS first_sale_date,

        MAX(CASE
            WHEN is_delivered THEN order_date
        END) AS last_sale_date

    FROM order_details

    GROUP BY product_id

),
product_metrics AS (

    SELECT
        -- Product attributes
        p.product_id,
        p.product_name,
        p.product_category,
        p.catalog_price,

        -- Order metrics
        COALESCE(a.total_orders, 0)
            AS total_orders,

        COALESCE(a.delivered_orders, 0)
            AS delivered_orders,

        COALESCE(a.unique_customers, 0)
            AS unique_customers,

        -- Quantity metrics
        COALESCE(a.total_units_ordered, 0)
            AS total_units_ordered,

        COALESCE(a.units_sold, 0)
            AS units_sold,

        -- Financial metrics
        COALESCE(a.total_order_value, 0)
            AS total_order_value,

        COALESCE(a.delivered_sales, 0)
            AS delivered_sales,

        COALESCE(a.pending_sales, 0)
            AS pending_sales,

        COALESCE(a.cancelled_value, 0)
            AS cancelled_value,

        COALESCE(a.delivered_price_variance, 0)
            AS delivered_price_variance,

        -- Date metrics
        a.first_sale_date,
        a.last_sale_date

    FROM products p

    LEFT JOIN aggregated_sales a
        ON p.product_id = a.product_id

),
final AS (

    SELECT
        *,

        -- Weighted average selling price
        ROUND(
            delivered_sales / NULLIF(units_sold, 0),
            2
        ) AS average_selling_price,

        -- Average delivered value per product order
        ROUND(
            delivered_sales / NULLIF(delivered_orders, 0),
            2
        ) AS avg_sales_per_order,

        -- Product sales ranking
        DENSE_RANK() OVER (
            ORDER BY delivered_sales DESC
        ) AS sales_rank,

        -- Product ranking within category
        DENSE_RANK() OVER (
            PARTITION BY product_category
            ORDER BY delivered_sales DESC
        ) AS category_sales_rank,

        -- Revenue contribution
        ROUND(
            100.0 * delivered_sales
            / NULLIF(SUM(delivered_sales) OVER (), 0),
            2
        ) AS revenue_contribution_pct,

        -- Revenue contribution within category
        ROUND(
            100.0 * delivered_sales
            / NULLIF(
                SUM(delivered_sales) OVER (
                    PARTITION BY product_category
                ),
                0
            ),
            2
        ) AS category_revenue_pct,

        -- Product sales classification
        CASE
            WHEN total_orders = 0 THEN 'NEVER_ORDERED'
            WHEN delivered_orders = 0 THEN 'NO_DELIVERED_SALES'
            ELSE 'SOLD'
        END AS sales_status

    FROM product_metrics

)

SELECT *
FROM final