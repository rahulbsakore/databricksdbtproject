-- =====================================================
-- Macro: generate_schema_name
-- Purpose: Route retail models to designated schemas
-- Author: Rahul Sakore
-- =====================================================

{% macro generate_schema_name(custom_schema_name, node) -%}

    {%- set default_schema = target.schema -%}

    {%- if custom_schema_name is none -%}

        {{ default_schema }}

    {%- elif target.name == 'dev'
        and default_schema == 'retail_silver'
        and node.package_name == 'dbt_retail'
        and custom_schema_name | trim in [
            'retail_gold',
            'retail_snapshots'
        ] -%}

        {{ custom_schema_name | trim }}

    {%- else -%}

        {{ default_schema }}_{{ custom_schema_name | trim }}

    {%- endif -%}

{%- endmacro %}