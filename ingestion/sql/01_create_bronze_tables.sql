-- =====================================================
-- Project: Retail Analytics Lakehouse
-- Purpose: Create Bronze Delta tables
-- Author: Rahul Sakore
-- =====================================================

-- =====================================================
-- Bronze Customers
-- =====================================================

CREATE TABLE IF NOT EXISTS
    workspace.retail_bronze.raw_customers
(
    customer_id              STRING,
    first_name               STRING,
    last_name                STRING,
    email                    STRING,
    country                  STRING,
    created_at               STRING,

    -- Ingestion metadata
    _source_file             STRING,
    _file_modification_time  TIMESTAMP,
    _ingested_at             TIMESTAMP
)
USING DELTA
COMMENT 'Raw customer records with ingestion metadata';

-- =====================================================
-- Bronze Products
-- =====================================================

CREATE TABLE IF NOT EXISTS
    workspace.retail_bronze.raw_products
(
    product_id               STRING,
    product_name             STRING,
    category                 STRING,
    price                    STRING,

    -- Ingestion metadata
    _source_file             STRING,
    _file_modification_time  TIMESTAMP,
    _ingested_at             TIMESTAMP
)
USING DELTA
COMMENT 'Raw product records with ingestion metadata';

-- =====================================================
-- Bronze Orders
-- =====================================================

CREATE TABLE IF NOT EXISTS
    workspace.retail_bronze.raw_orders
(
    order_id                 STRING,
    customer_id              STRING,
    order_date               STRING,
    status                   STRING,
    total_amount             STRING,

    -- Ingestion metadata
    _source_file             STRING,
    _file_modification_time  TIMESTAMP,
    _ingested_at             TIMESTAMP
)
USING DELTA
COMMENT 'Raw order records with ingestion metadata';

-- =====================================================
-- Bronze Order Items
-- =====================================================

CREATE TABLE IF NOT EXISTS
    workspace.retail_bronze.raw_order_items
(
    order_item_id            STRING,
    order_id                 STRING,
    product_id               STRING,
    quantity                 STRING,
    unit_price               STRING,

    -- Ingestion metadata
    _source_file             STRING,
    _file_modification_time  TIMESTAMP,
    _ingested_at             TIMESTAMP
)
USING DELTA
COMMENT 'Raw order line item records with ingestion metadata';
