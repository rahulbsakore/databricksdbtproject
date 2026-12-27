-- =====================================================
-- Model: int_order_summary
-- Purpose: Aggregate order lines to order-level metrics
-- Grain: One record per order
-- Author: Rahul Sakore
-- =====================================================

WITH orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

order_details AS (

    SELECT *
    FROM {{ ref('int_order_details') }}

),

aggregated_items AS (

    SELECT
        order_id,

        COUNT(*) AS order_line_count,

        COUNT(DISTINCT product_id)
            AS distinct_product_count,

        SUM(quantity) AS total_units,

        SUM(line_amount)
            AS calculated_order_amount,

        SUM(total_price_variance)
            AS total_price_variance

    FROM order_details

    GROUP BY order_id

),

final AS (

    SELECT
        -- Order identifiers
        o.order_id,
        o.customer_id,

        -- Order attributes
        o.order_date,
        o.order_status,

        -- Order metrics
        COALESCE(a.order_line_count, 0)
            AS order_line_count,

        COALESCE(a.distinct_product_count, 0)
            AS distinct_product_count,

        COALESCE(a.total_units, 0)
            AS total_units,

        -- Financial measures
        o.order_amount AS header_order_amount,

        a.calculated_order_amount,

        a.total_price_variance,

        -- Order status flags
        o.is_delivered,
        o.is_cancelled,
        o.is_pending,

        -- Data quality flag
        CASE
            WHEN a.order_id IS NULL THEN TRUE
            ELSE FALSE
        END AS is_missing_order_items,

        -- Metadata
        o._ingested_at

    FROM orders o

    LEFT JOIN aggregated_items a
        ON o.order_id = a.order_id

)

SELECT *
FROM final