-- =====================================================
-- Model: stg_products
-- Purpose: Clean and standardize product records
-- Author: Rahul Sakore
-- =====================================================

WITH source_data AS (

    SELECT *
    FROM {{ source('retail', 'raw_products') }}

),

cleaned AS (

    SELECT
        NULLIF(TRIM(product_id), '') AS product_id,

        NULLIF(TRIM(product_name), '') AS product_name,

        INITCAP(NULLIF(TRIM(category), '')) AS product_category,


       TRY_CAST(price AS DECIMAL(12,2)) AS catalog_price,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM source_data

),

final AS (

    SELECT
        product_id,
        product_name,
        product_category,
        catalog_price,
        _source_file,
        _file_modification_time,
        _ingested_at

    FROM cleaned

)

SELECT *
FROM final