-- =====================================================
-- Model: fct_orders
-- Purpose: Maintain order-level transaction measures
-- Grain: One record per order
-- Author: Rahul Sakore
-- =====================================================

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_key',
        on_schema_change='fail'
    )
}}


WITH order_summary AS (

    SELECT *
    FROM {{ ref('int_order_summary') }}

),

customers AS (

    -- Customer dimension lookup columns

    SELECT
        customer_key,
        customer_id,
        order_valid_from,
        order_valid_to_exclusive

    FROM {{ ref('dim_customers') }}

),

dates AS (

    -- Date dimension lookup columns
        SELECT
        date_key,
        calendar_date

    FROM {{ ref('dim_date') }}

),

joined AS (

    SELECT
        -- Transaction identifier
        os.order_id,

        -- Dimension foreign keys
        c.customer_key,
        d.date_key,

        -- Order attributes
        os.order_status,

        -- Order metrics
        os.order_line_count,
        os.distinct_product_count,
        os.total_units,

        -- Financial measures
        os.header_order_amount,
        os.calculated_order_amount,

        -- Business flags
        os.is_delivered,
        os.is_pending,
        os.is_cancelled,

        -- Data quality flag
        os.is_missing_order_items,

        -- Audit metadata
        os._ingested_at

    FROM order_summary os

    LEFT JOIN customers c
        ON os.customer_id = c.customer_id
       AND os.order_date >= c.order_valid_from
       AND (os.order_date < c.order_valid_to_exclusive
            OR c.order_valid_to_exclusive IS NULL)

    LEFT JOIN dates d
        ON os.order_date = d.calendar_date

),

final AS (

    SELECT
        -- Fact primary key
        {{ dbt_utils.generate_surrogate_key(
            ['order_id']
        ) }} AS order_key,

        -- Dimension foreign keys
        customer_key,
        date_key,

        -- Degenerate dimension
        order_id,

        -- Order attributes
        order_status,

        -- Order metrics
        order_line_count,
        distinct_product_count,
        total_units,

        -- Financial measures
        header_order_amount,
        calculated_order_amount,

        -- Financial reconciliation
        CAST(
            calculated_order_amount - header_order_amount
            AS DECIMAL(26,2)
        ) AS amount_difference,

        -- Business flags
        is_delivered,
        is_pending,
        is_cancelled,

        -- Data quality flags
        is_missing_order_items,

        CASE
            WHEN customer_key IS NULL
              OR date_key IS NULL
                THEN TRUE
            ELSE FALSE
        END AS has_missing_dimension,

        -- Audit metadata
        _ingested_at

    FROM joined

)

SELECT *
FROM final

{% if is_incremental() %}

EXCEPT

SELECT
    order_key,
    customer_key,
    date_key,
    order_id,
    order_status,
    order_line_count,
    distinct_product_count,
    total_units,
    header_order_amount,
    calculated_order_amount,
    amount_difference,
    is_delivered,
    is_pending,
    is_cancelled,
    is_missing_order_items,
    has_missing_dimension,
    _ingested_at

FROM {{ this }}

{% endif %}
