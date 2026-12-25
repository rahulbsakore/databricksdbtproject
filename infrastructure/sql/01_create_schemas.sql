-- =====================================================
-- Project: Retail Analytics Lakehouse
-- Purpose: Create schemas for the retail data pipeline
-- Author: Rahul Sakore
-- =====================================================

-- Landing layer
CREATE SCHEMA IF NOT EXISTS workspace.retail_landing
COMMENT 'Landing area for incoming retail source files';

-- Bronze layer
CREATE SCHEMA IF NOT EXISTS workspace.retail_bronze
COMMENT 'Raw retail data ingested from source systems';

-- Silver layer
CREATE SCHEMA IF NOT EXISTS workspace.retail_silver
COMMENT 'Cleaned and standardized retail data';

-- Gold layer
CREATE SCHEMA IF NOT EXISTS workspace.retail_gold
COMMENT 'Business-ready dimensional models and analytics';

-- Snapshot layer
CREATE SCHEMA IF NOT EXISTS workspace.retail_snapshots
COMMENT 'Historical tracking of changes to source records';