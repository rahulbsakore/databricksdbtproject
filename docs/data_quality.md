# Data quality and reconciliation

[Run evidence](execution_evidence.md) · [Source contract](source_data_analysis.md)

## What the job enforces

| Check | Where it runs |
|---|---|
| Required raw keys, unique product and order-item IDs | [Bronze source tests](../dbt_retail/models/staging/retail/_retail_sources.yml) |
| Required fields, uniqueness, accepted codes and customer, product and order relationships | [Staging tests](../dbt_retail/models/staging/retail/_retail_models.yml) |
| One row per existing order and line ID with a non-null customer key | [Singular fact test](../dbt_retail/tests/assert_customer_fact_grain.sql) |

The fact test detects duplicated joins and missing keys. A completely absent business ID needs a separate source-to-target check. The job executes these dbt tests through `dbt build`. A failed upstream test can skip dependent resources.

[Bronze validation SQL](../ingestion/sql/03_validate_bronze_tables.sql) is a separate diagnostic. It uses initial counts and global key uniqueness. Both can flag legitimate later versions. A query returning a failure label does not itself stop the job.

## Manual checks

Compare this output before and after a retry with unchanged input. Repeat for other tables as needed.

```sql
SELECT _source_file, _ingested_at, COUNT(*) AS rows_loaded,
       COUNT(DISTINCT customer_id) AS customer_ids
FROM workspace.retail_bronze.raw_customers
GROUP BY _source_file, _ingested_at
ORDER BY _ingested_at;
```

Find customer rows tied on every staging sort field. Investigate conflicting payloads before interpreting country history.

```sql
SELECT TRIM(customer_id) AS id, _source_file, _ingested_at,
       _file_modification_time, COUNT(*) AS candidates
FROM workspace.retail_bronze.raw_customers
GROUP BY TRIM(customer_id), _source_file, _ingested_at, _file_modification_time
HAVING COUNT(*) > 1;
```

Check for more or fewer than one current customer version and for missing orders.

```sql
SELECT customer_id
FROM workspace.retail_gold.dim_customers
GROUP BY customer_id
HAVING COUNT_IF(is_current) <> 1;

SELECT s.order_id
FROM workspace.retail_silver.stg_orders s
LEFT ANTI JOIN workspace.retail_gold.fct_orders f ON s.order_id = f.order_id;
```

Review the [header reconciliation](../README.md) separately. Financial differences can exist even when all technical tests pass.
