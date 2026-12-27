-- =====================================================
-- Model: stg_order_items
-- Purpose: Clean and standardize order_items records
-- Author: Rahul Sakore
-- =====================================================

WITH source_data AS (

    SELECT *
    FROM {{ source('retail', 'raw_order_items') }}

),

cleaned AS (

    SELECT
        NULLIF(TRIM(order_item_id), '') AS order_item_id,

        NULLIF(TRIM(order_id), '') AS order_id,

        NULLIF(TRIM(product_id), '') AS product_id,

        TRY_CAST(quantity AS INT) AS quantity,

        TRY_CAST(unit_price AS DECIMAL(12,2)) AS unit_price,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM source_data

),
final AS (

    SELECT
        order_item_id,
        order_id,
        product_id,
        quantity,
        unit_price,

        CAST(
            quantity * unit_price AS DECIMAL(24,2)
        ) AS line_amount,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM cleaned

)


SELECT *
FROM final