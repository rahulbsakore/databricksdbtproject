-- =====================================================
-- Model: dim_customers
-- Purpose: Maintain customer attribute history
-- Grain: One record per customer per historical version
-- SCD Type: Type 2
-- Author: Rahul Sakore
-- =====================================================

WITH customer_snapshot AS (

    SELECT
        customer_id,
        first_name,
        last_name,
        full_name,
        country_code,
        customer_created_at,

        -- Snapshot metadata
        dbt_scd_id,
        dbt_updated_at,
        dbt_valid_from,
        dbt_valid_to

    FROM {{ ref('scd_customers') }}

),

versioned_customers AS (

    SELECT
        *,

        -- Historical version sequence
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY dbt_valid_from, dbt_scd_id
        ) AS customer_version,

        -- Current record indicator
        CASE
            WHEN dbt_valid_to IS NULL THEN TRUE
            ELSE FALSE
        END AS is_current

    FROM customer_snapshot

),

final AS (

    SELECT
        -- Surrogate key
        dbt_scd_id AS customer_key,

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
            AS registration_month,

        -- SCD Type 2 attributes
        customer_version,

        dbt_valid_from AS valid_from,

        dbt_valid_to AS valid_to,

        -- Orders have day precision. Use the last version active that day.
        -- Before snapshots began, assume the first observed attributes
        -- applied from registration. Keep actual snapshot times above.
        CASE
            WHEN customer_version = 1
                THEN CAST(customer_created_at AS DATE)
            ELSE CAST(dbt_valid_from AS DATE)
        END AS order_valid_from,
        CAST(dbt_valid_to AS DATE) AS order_valid_to_exclusive,

        is_current,

        -- Audit metadata
        dbt_updated_at AS last_updated_at

    FROM versioned_customers

)

SELECT *
FROM final
