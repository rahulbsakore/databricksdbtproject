-- =====================================================
-- Model: stg_customers
-- Purpose: Clean and standardize customer records
-- Author: Rahul Sakore
-- =====================================================

WITH source_data AS (

    SELECT *
    FROM {{ source('retail', 'raw_customers') }}

),

cleaned AS (

    SELECT
        NULLIF(TRIM(customer_id), '') AS customer_id,

        NULLIF(TRIM(first_name), '') AS first_name,

        NULLIF(TRIM(last_name), '') AS last_name,

        LOWER(NULLIF(TRIM(email), '')) AS email,

        CASE
            WHEN UPPER(TRIM(country)) = 'UK' THEN 'GB'
            ELSE UPPER(NULLIF(TRIM(country), ''))
        END AS country_code,

        TRY_CAST(created_at AS TIMESTAMP)
            AS customer_created_at,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM source_data

),

final AS (

    SELECT
        customer_id,
        first_name,
        last_name,

        NULLIF(
            CONCAT_WS(' ', first_name, last_name),
            ''
        ) AS full_name,

        email,
        country_code,
        customer_created_at,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM cleaned

)

SELECT *
FROM final