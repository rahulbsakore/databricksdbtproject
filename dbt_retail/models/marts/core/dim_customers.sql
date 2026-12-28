-- =====================================================
-- Model: dim_customers
-- Purpose: Maintain current customer dimension attributes
-- Grain: One record per customer
-- SCD Type: Type 1
-- Author: Rahul Sakore
-- =====================================================

WITH customers AS (

    SELECT
        customer_id,
        first_name,
        last_name,
        full_name,
        country_code,
        customer_created_at

    FROM {{ ref('stg_customers') }}

),

final AS (

    SELECT
        -- Generate customer surrogate key
   
        {{ dbt_utils.generate_surrogate_key(
            ['customer_id']
        ) }} AS customer_key,

        -- Natural key
        customer_id,

        -- Customer attributes
        first_name,
        last_name,
        full_name,
        country_code,

      -- Registration attributes
        customer_created_at,

        CAST(customer_created_at AS DATE)
            AS registration_date,

        YEAR(customer_created_at)
            AS registration_year,

        MONTH(customer_created_at)
            AS registration_month
            FROM customers

)

SELECT *
FROM final