-- =====================================================
-- Model: dim_products
-- Purpose: Maintain current product dimension attributes
-- Grain: One record per product
-- SCD Type: Type 1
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

final AS (

    SELECT
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(
            ['product_id']
        ) }} AS product_key,

        -- Natural key
        product_id,

        -- Product attributes
        product_name,
        product_category,
        catalog_price

    FROM products

)

SELECT *
FROM final