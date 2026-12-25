-- =====================================================
-- Project: Retail Analytics Lakehouse
-- Purpose: Load source CSV files into Bronze Delta tables
-- Author: Rahul Sakore
-- =====================================================

-- =====================================================
-- Load Bronze Customers
-- =====================================================

COPY INTO workspace.retail_bronze.raw_customers
FROM
(
    SELECT
        customer_id,
        first_name,
        last_name,
        email,
        country,
        created_at,
        _metadata.file_name AS _source_file,
        _metadata.file_modification_time AS _file_modification_time,
        current_timestamp() AS _ingested_at

    FROM '/Volumes/workspace/retail_landing/retail_files/customers/'
)
FILEFORMAT = CSV
FORMAT_OPTIONS (
    'header' = 'true',
    'inferSchema' = 'false'
);

-- =====================================================
-- Load Bronze Products
-- =====================================================

COPY INTO workspace.retail_bronze.raw_products
FROM
(
    SELECT
        product_id,
        product_name,
        category,
        price,
        _metadata.file_name AS _source_file,
        _metadata.file_modification_time AS _file_modification_time,
        current_timestamp() AS _ingested_at

    FROM '/Volumes/workspace/retail_landing/retail_files/products/'
)
FILEFORMAT = CSV
FORMAT_OPTIONS (
    'header' = 'true',
    'inferSchema' = 'false'
);

-- =====================================================
-- Load Bronze Orders
-- =====================================================

COPY INTO workspace.retail_bronze.raw_orders
FROM
(
    SELECT
        order_id,
        customer_id,
        order_date,
        status,
        total_amount,
        _metadata.file_name AS _source_file,
        _metadata.file_modification_time AS _file_modification_time,
        current_timestamp() AS _ingested_at

    FROM '/Volumes/workspace/retail_landing/retail_files/orders/'
)
FILEFORMAT = CSV
FORMAT_OPTIONS (
    'header' = 'true',
    'inferSchema' = 'false'
);

-- =====================================================
-- Load Bronze Order Items
-- =====================================================

COPY INTO workspace.retail_bronze.raw_order_items
FROM
(
    SELECT
        order_item_id,
        order_id,
        product_id,
        quantity,
        unit_price,
        _metadata.file_name AS _source_file,
        _metadata.file_modification_time AS _file_modification_time,
        current_timestamp() AS _ingested_at

    FROM '/Volumes/workspace/retail_landing/retail_files/order_items/'
)
FILEFORMAT = CSV
FORMAT_OPTIONS (
    'header' = 'true',
    'inferSchema' = 'false'
);
