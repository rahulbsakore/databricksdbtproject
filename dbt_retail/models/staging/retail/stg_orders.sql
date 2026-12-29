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

        COALESCE(
            TRY_CAST(order_date AS DATE),

            CAST(
                TRY_TO_TIMESTAMP(order_date, 'M/d/yyyy')
                AS DATE
            )
        ) AS order_date,

        LOWER(NULLIF(TRIM(status), '')) AS order_status,
        TRY_CAST(total_amount AS DECIMAL(12,2)) AS order_amount,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM source_data

),
deduplicated AS (

    SELECT *
    FROM cleaned

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY order_id
        ORDER BY
            _ingested_at DESC,
            _file_modification_time DESC,
            _source_file DESC
    ) = 1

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

    FROM deduplicated

)

SELECT *
FROM final