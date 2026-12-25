-- =====================================================
-- Project: Retail Analytics Lakehouse
-- Purpose: Validate Bronze layer data quality
-- Author: Rahul Sakore
-- =====================================================

-- =====================================================
-- Validation 1: Initial CSV batch counts (update when adding batches)
-- =====================================================

WITH record_counts AS
(
    SELECT
        'raw_customers' AS table_name,
        10 AS expected_count,
        COUNT(*) AS actual_count
    FROM workspace.retail_bronze.raw_customers

    UNION ALL

    SELECT
        'raw_products',
        10,
        COUNT(*)
    FROM workspace.retail_bronze.raw_products

    UNION ALL

    SELECT
        'raw_orders',
        20,
        COUNT(*)
    FROM workspace.retail_bronze.raw_orders

    UNION ALL

    SELECT
        'raw_order_items',
        30,
        COUNT(*)
    FROM workspace.retail_bronze.raw_order_items
)

SELECT
    table_name,
    expected_count,
    actual_count,
    actual_count - expected_count AS difference,

    CASE
        WHEN actual_count = expected_count THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM record_counts
ORDER BY table_name;

-- =====================================================
-- Validation 2: Primary key quality across all four tables
-- Trim keys and count blanks as missing. Duplicate counts exclude missing keys.
-- =====================================================

WITH source_keys AS (
    SELECT 'raw_customers' AS table_name, customer_id AS source_id
    FROM workspace.retail_bronze.raw_customers

    UNION ALL

    SELECT 'raw_products' AS table_name, product_id AS source_id
    FROM workspace.retail_bronze.raw_products

    UNION ALL

    SELECT 'raw_orders' AS table_name, order_id AS source_id
    FROM workspace.retail_bronze.raw_orders

    UNION ALL

    SELECT 'raw_order_items' AS table_name, order_item_id AS source_id
    FROM workspace.retail_bronze.raw_order_items
),
normalized_keys AS (
    SELECT
        table_name,
        NULLIF(TRIM(source_id), '') AS key_value
    FROM source_keys
)
SELECT
    table_name,
    COUNT(*) AS total_records,
    COUNT(DISTINCT key_value) AS unique_ids,
    COUNT(*) - COUNT(key_value) AS missing_ids,
    COUNT(key_value) - COUNT(DISTINCT key_value) AS duplicate_records
FROM normalized_keys
GROUP BY table_name
ORDER BY table_name;

-- =====================================================
-- Validation 3: Referential integrity
-- =====================================================

SELECT
    'Orders without customers' AS validation_name,
    COUNT(*) AS orphan_records
FROM workspace.retail_bronze.raw_orders AS o
LEFT ANTI JOIN workspace.retail_bronze.raw_customers AS c
    ON NULLIF(TRIM(o.customer_id), '') = TRIM(c.customer_id)

UNION ALL

SELECT
    'Order items without orders' AS validation_name,
    COUNT(*) AS orphan_records
FROM workspace.retail_bronze.raw_order_items AS oi
LEFT ANTI JOIN workspace.retail_bronze.raw_orders AS o
    ON NULLIF(TRIM(oi.order_id), '') = TRIM(o.order_id)

UNION ALL

SELECT
    'Order items without products' AS validation_name,
    COUNT(*) AS orphan_records
FROM workspace.retail_bronze.raw_order_items AS oi
LEFT ANTI JOIN workspace.retail_bronze.raw_products AS p
    ON NULLIF(TRIM(oi.product_id), '') = TRIM(p.product_id)
ORDER BY 1;

-- =====================================================
-- Validation 4: Ingestion metadata completeness
-- =====================================================

SELECT
    'raw_customers' AS table_name,
    COUNT(*) AS total_records,
    COUNT(*) - COUNT(NULLIF(TRIM(_source_file), '')) AS missing_source_file,
    COUNT(*) - COUNT(_file_modification_time) AS missing_file_timestamp,
    COUNT(*) - COUNT(_ingested_at) AS missing_ingestion_timestamp,
    MIN(_ingested_at) AS first_ingestion,
    MAX(_ingested_at) AS latest_ingestion
FROM workspace.retail_bronze.raw_customers

UNION ALL

SELECT
    'raw_products' AS table_name,
    COUNT(*) AS total_records,
    COUNT(*) - COUNT(NULLIF(TRIM(_source_file), '')) AS missing_source_file,
    COUNT(*) - COUNT(_file_modification_time) AS missing_file_timestamp,
    COUNT(*) - COUNT(_ingested_at) AS missing_ingestion_timestamp,
    MIN(_ingested_at) AS first_ingestion,
    MAX(_ingested_at) AS latest_ingestion
FROM workspace.retail_bronze.raw_products

UNION ALL

SELECT
    'raw_orders' AS table_name,
    COUNT(*) AS total_records,
    COUNT(*) - COUNT(NULLIF(TRIM(_source_file), '')) AS missing_source_file,
    COUNT(*) - COUNT(_file_modification_time) AS missing_file_timestamp,
    COUNT(*) - COUNT(_ingested_at) AS missing_ingestion_timestamp,
    MIN(_ingested_at) AS first_ingestion,
    MAX(_ingested_at) AS latest_ingestion
FROM workspace.retail_bronze.raw_orders

UNION ALL

SELECT
    'raw_order_items' AS table_name,
    COUNT(*) AS total_records,
    COUNT(*) - COUNT(NULLIF(TRIM(_source_file), '')) AS missing_source_file,
    COUNT(*) - COUNT(_file_modification_time) AS missing_file_timestamp,
    COUNT(*) - COUNT(_ingested_at) AS missing_ingestion_timestamp,
    MIN(_ingested_at) AS first_ingestion,
    MAX(_ingested_at) AS latest_ingestion
FROM workspace.retail_bronze.raw_order_items
ORDER BY 1;
