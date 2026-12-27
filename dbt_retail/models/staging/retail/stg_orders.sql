-- =====================================================
-- Model: stg_orders
-- Purpose: Clean and standardize orders records
-- Author: Rahul Sakore
-- =====================================================

WITH source_data AS (

    SELECT *
    FROM {{ source('retail', 'raw_orders') }}

),

cleaned AS (

    SELECT
        NULLIF(TRIM(order_id), '') AS order_id,

        NULLIF(TRIM(customer_id), '') AS customer_id,

        TRY_CAST(order_date AS date)
            AS order_date,

        LOWER(NULLIF(TRIM(status), '')) AS order_status,
        TRY_CAST(total_amount AS DECIMAL(12,2)) AS order_amount,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM source_data

),

final AS (

    SELECT
        order_id,
        customer_id,
        order_date,
        order_status,
        order_amount,

        CASE
            WHEN order_status = 'delivered' THEN TRUE
            ELSE FALSE
        END AS is_delivered,

        CASE
            WHEN order_status = 'cancelled' THEN TRUE
            ELSE FALSE
        END AS is_cancelled,

        CASE
            WHEN order_status IN ('processing', 'shipped')
                THEN TRUE
            ELSE FALSE
        END AS is_pending,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM cleaned

)

SELECT *
FROM final