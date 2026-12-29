-- =====================================================
-- Model: fct_sales
-- Purpose: Maintain order-line-level sales transactions
-- Grain: One record per order item
-- Author: Rahul Sakore
-- =====================================================

WITH order_details AS (

    SELECT *
    FROM {{ ref('int_order_details') }}

),

customers AS (

    SELECT
        customer_key,
        customer_id,
        order_valid_from,
        order_valid_to_exclusive

    FROM {{ ref('dim_customers') }}

),

products AS (

    SELECT
        product_key,
        product_id

    FROM {{ ref('dim_products') }}

),

dates AS (

    SELECT
        date_key,
        calendar_date

    FROM {{ ref('dim_date') }}

),
joined AS (

    SELECT
        -- Business identifiers
        od.order_item_id,
        od.order_id,

        -- Dimension keys
        c.customer_key,
        p.product_key,
        d.date_key,

        -- Transaction attributes
        od.order_status,

        -- Transaction measures
        od.quantity,
        od.unit_price,
        od.line_amount,

        -- Price variance
        od.unit_price_variance,
        od.total_price_variance,

        -- Business flags
        od.is_delivered,
        od.is_cancelled,
        od.is_pending,

        -- Metadata
        od._source_file,
        od._ingested_at

    FROM order_details od

    LEFT JOIN customers c
        ON od.customer_id = c.customer_id
       AND od.order_date >= c.order_valid_from
       AND (od.order_date < c.order_valid_to_exclusive
            OR c.order_valid_to_exclusive IS NULL)

    LEFT JOIN products p
        ON od.product_id = p.product_id

    LEFT JOIN dates d
        ON od.order_date = d.calendar_date

),
final AS (

    SELECT
        -- Fact primary key
        {{ dbt_utils.generate_surrogate_key(
            ['order_item_id']
        ) }} AS sales_key,

        -- Dimension foreign keys
        customer_key,
        product_key,
        date_key,

        -- Degenerate dimensions
        order_id,
        order_item_id,

        -- Transaction attributes
        order_status,

        -- Base measures
        quantity,
        unit_price,
        line_amount,

        -- Delivered sales
        CASE
            WHEN is_delivered THEN line_amount
            ELSE 0
        END AS delivered_sales_amount,

        -- Pending sales
        CASE
            WHEN is_pending THEN line_amount
            ELSE 0
        END AS pending_sales_amount,

        -- Cancelled sales
        CASE
            WHEN is_cancelled THEN line_amount
            ELSE 0
        END AS cancelled_amount,

        -- Delivered quantity
        CASE
            WHEN is_delivered THEN quantity
            ELSE 0
        END AS units_sold,

        -- Price variance
        unit_price_variance,
        total_price_variance,

        -- Business flags
        is_delivered,
        is_pending,
        is_cancelled,

        -- Data quality flag
        CASE
            WHEN customer_key IS NULL
              OR product_key IS NULL
              OR date_key IS NULL
                THEN TRUE
            ELSE FALSE
        END AS has_missing_dimension,

        -- Audit columns
        _source_file,
        _ingested_at

    FROM joined

)

SELECT *
FROM final
