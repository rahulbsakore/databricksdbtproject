-- =====================================================
-- Model: int_order_details
-- Purpose: Enrich order items with order and product data
-- Grain: One record per order item
-- Author: Rahul Sakore
-- =====================================================

WITH orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

order_items AS (

    SELECT *
    FROM {{ ref('stg_order_items') }}

),

products AS (

    SELECT *
    FROM {{ ref('stg_products') }}

),

joined AS (

    SELECT
        -- Order identifiers
        oi.order_item_id,
        oi.order_id,
        o.customer_id,
        oi.product_id,

        -- Order attributes
        o.order_date,
        o.order_status,

        -- Product attributes
        p.product_name,
        p.product_category,

        -- Transaction measures
        oi.quantity,
        oi.unit_price,
        oi.line_amount,

        -- Catalog measures
        p.catalog_price,

        -- Order status flags
        o.is_delivered,
        o.is_cancelled,
        o.is_pending,

        -- Ingestion metadata
        oi._source_file,
        oi._ingested_at

    FROM order_items oi

    LEFT JOIN orders o
        ON oi.order_id = o.order_id

    LEFT JOIN products p
        ON oi.product_id = p.product_id

),

final AS (

    SELECT
        *,

        CAST(
            unit_price - catalog_price
            AS DECIMAL(13,2)
        ) AS unit_price_variance,

        CAST(
            quantity * (unit_price - catalog_price)
            AS DECIMAL(24,2)
        ) AS total_price_variance,

        CASE
            WHEN catalog_price IS NULL
                OR unit_price IS NULL
                THEN 'UNKNOWN'
            WHEN unit_price < catalog_price
                THEN 'BELOW_CATALOG'
            WHEN unit_price > catalog_price
                THEN 'ABOVE_CATALOG'
            ELSE 'AT_CATALOG'
        END AS price_variance_status

    FROM joined

)

SELECT *
FROM final