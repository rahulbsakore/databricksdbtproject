-- =====================================================
-- Project: Retail Analytics Lakehouse
-- Purpose: Create managed volume for retail source files
-- Author: Rahul Sakore
-- =====================================================

-- Create landing volume for incoming retail datasets

CREATE VOLUME IF NOT EXISTS
    workspace.retail_landing.retail_files
COMMENT 'Managed volume for incoming retail source files';