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

        COALESCE(
            TRY_CAST(TRIM(created_at) AS TIMESTAMP),

            TRY_TO_TIMESTAMP(
                TRIM(created_at),
                'M/d/yyyy H:mm'
            )
        ) AS customer_created_at,

        _source_file,
        _file_modification_time,
        _ingested_at

    FROM source_data

),

deduplicated AS (

    SELECT *
    FROM cleaned

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY customer_id

        ORDER BY
            _ingested_at DESC,
            _file_modification_time DESC,
            _source_file DESC
    ) = 1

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

    FROM deduplicated

)

SELECT *
FROM final