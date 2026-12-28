-- =====================================================
-- Model: dim_date
-- Purpose: Generate calendar and fiscal date attributes
-- Grain: One record per calendar date
-- Author: Rahul Sakore
-- =====================================================

WITH date_spine AS (

    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('" ~ var('date_dimension_start') ~ "' as date)",
        end_date="cast('" ~ var('date_dimension_end') ~ "' as date)"
    ) }}

),

dates AS (

    SELECT
        CAST(date_day AS DATE) AS calendar_date

    FROM date_spine

),
calendar_attributes AS (

    SELECT
        -- Date key
        CAST(
            DATE_FORMAT(calendar_date, 'yyyyMMdd')
            AS INT
        ) AS date_key,

        calendar_date,

        -- Year attributes
        YEAR(calendar_date) AS calendar_year,

        -- Quarter attributes
        QUARTER(calendar_date) AS quarter_number,

        CONCAT(
            'Q',
            QUARTER(calendar_date)
        ) AS quarter_name,

        -- Month attributes
        MONTH(calendar_date) AS month_number,

        DATE_FORMAT(calendar_date, 'MMMM')
            AS month_name,

        DATE_FORMAT(calendar_date, 'MMM')
            AS month_short_name,

        DATE_FORMAT(calendar_date, 'yyyy-MM')
            AS year_month,

        CAST(
            DATE_FORMAT(calendar_date, 'yyyyMM')
            AS INT
        ) AS year_month_key,

        -- Week attributes
        WEEKOFYEAR(calendar_date) AS week_number,

        -- Day attributes
        DAYOFMONTH(calendar_date) AS day_of_month,

        DAYOFYEAR(calendar_date) AS day_of_year,

        WEEKDAY(calendar_date) + 1 AS day_of_week,

        DATE_FORMAT(calendar_date, 'EEEE')
            AS day_name,

        DATE_FORMAT(calendar_date, 'EEE')
            AS day_short_name,

        -- Weekend indicator
        CASE
            WHEN WEEKDAY(calendar_date) IN (5, 6)
                THEN TRUE
            ELSE FALSE
        END AS is_weekend,

        -- Month boundaries
        TRUNC(calendar_date, 'MONTH')
            AS month_start_date,

        LAST_DAY(calendar_date)
            AS month_end_date,

        -- Month-end indicator
        CASE
            WHEN calendar_date = LAST_DAY(calendar_date)
                THEN TRUE
            ELSE FALSE
        END AS is_month_end

    FROM dates

),
fiscal_attributes AS (

    SELECT
        *,

        -- Fiscal year ending year
        YEAR(
            ADD_MONTHS(
                calendar_date,
                PMOD(
                    13 - {{ var('fiscal_year_start_month') }},
                    12
                )
            )
        ) AS fiscal_year,

        -- Fiscal month number
        PMOD(
            month_number
            - {{ var('fiscal_year_start_month') }},
            12
        ) + 1 AS fiscal_month,

        -- Fiscal quarter
        CAST(
            FLOOR(
                PMOD(
                    month_number
                    - {{ var('fiscal_year_start_month') }},
                    12
                ) / 3
            ) + 1 AS INT
        ) AS fiscal_quarter

    FROM calendar_attributes

)

SELECT *
FROM fiscal_attributes