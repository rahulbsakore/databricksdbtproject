# dbt_retail

[Project overview](../README.md) · [Setup and credentials](../docs/setup_guide.md) · [Model lineage](../docs/architecture.md)

Run from this directory after loading Bronze. The profile is `dbt_retail`. Target catalog `workspace` and base schema `retail_silver` route models through the [schema macro](macros/generate_schema_name.sql).

```sh
dbt deps
dbt debug
dbt ls --resource-type model snapshot --output json --output-keys name database schema
dbt build
```

| Change | Focused command |
|---|---|
| Preview dependencies without writing tables | `dbt ls --select +fct_sales` |
| Check customer parsing and staging tests | `dbt build --select stg_customers` |
| Capture current state after staging is ready | `dbt snapshot --select scd_customers` |
| Check order and line uniqueness in existing facts | `dbt test --select assert_customer_fact_grain` |
| Explore local lineage | `dbt docs generate` then `dbt docs serve` |

Use the complete build after a focused change to refresh dependent relations. Snapshot execution writes history. Verify the target before running it.

## Where changes belong

- [Sources](models/staging/retail/_retail_sources.yml) define external Bronze tables. [Staging tests](models/staging/retail/_retail_models.yml) describe cleaned attributes.
- [Intermediate SQL](models/intermediate) centralizes enrichment and aggregation.
- [Core models](models/marts/core) define the reporting tables. Order merges override the table default.
- [Project variables](dbt_project.yml) set the date range and fiscal start. [Package lock](package-lock.yml) records package resolution.

Keep profiles, compiled SQL, logs and generated documentation out of Git. The source CSVs load through Databricks, so the seeds directory is empty.
