# Build the lakehouse from a clean workspace

[Overview](../README.md) · [Job configuration](orchestration.md)

Use a development workspace with Unity Catalog, a SQL warehouse and permissions to create schemas, tables, views and a managed volume in `workspace`. The scripts use fixed names. Check for existing objects before running against a shared catalog.

## 1. Prepare the repository

PowerShell commands start outside the repository. The example uses Python 3.12 and Git.

```powershell
git clone https://github.com/rahulbsakore/databricksdbtproject.git
Set-Location databricksdbtproject
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
dbt --version
```

[Python requirements](../requirements.txt) pin dbt Core 1.12.8 and dbt-databricks 1.13.2. [dbt packages](../dbt_retail/packages.yml) pin dbt-utils 1.4.2.

## 2. Provision storage and load files

Run these SQL files in order using the Databricks SQL editor.

1. [Create schemas](../infrastructure/sql/01_create_schemas.sql)
2. [Create the landing volume](../infrastructure/sql/02_create_volumes.sql)
3. [Create empty Bronze Delta tables](../ingestion/sql/01_create_bronze_tables.sql)

Download the four original CSV files from the [tutorial repository](https://github.com/anirvandecodes/job-ready-dbt-databricks-data-engineering-project) under `seeds/`. The files and local change batches are excluded from this repository. Preserve the original headers and field order. In Catalog Explorer create these directories under `/Volumes/workspace/retail_landing/retail_files/` and upload one file to each.

| Directory | CSV | Initial rows |
|---|---|---:|
| `customers/` | `raw_customers.csv` | 10 |
| `products/` | `raw_products.csv` | 10 |
| `orders/` | `raw_orders.csv` | 20 |
| `order_items/` | `raw_order_items.csv` | 30 |

Run [COPY INTO](../ingestion/sql/02_load_bronze_tables.sql). Use the first result set from [Bronze diagnostics](../ingestion/sql/03_validate_bronze_tables.sql) to check the original batch. Complete the initial build before adding change files. A snapshot can capture only the state visible when it runs.

## 3. Configure local authentication

Create `%USERPROFILE%\.dbt\profiles.yml` outside the repository, merging this profile into any existing file. Copy the server hostname without the protocol and the HTTP path from the warehouse connection details. This example uses interactive OAuth.

```yaml
dbt_retail:
  target: dev
  outputs:
    dev:
      type: databricks
      catalog: workspace
      schema: retail_silver
      host: "<server-hostname>"
      http_path: "/sql/1.0/warehouses/<warehouse-id>"
      auth_type: oauth
      threads: 2
```

## 4. Verify targets and build

```powershell
Set-Location dbt_retail
dbt deps
dbt debug
dbt ls --resource-type model snapshot --output json --output-keys name database schema
dbt build
```

Before the build, check for `retail_silver`, `retail_gold` and `retail_snapshots`. Stop if a schema has a doubled prefix. A successful initial load should produce 20 order rows and 30 line rows for the sample described above.

```sql
SELECT COUNT(*) AS orders, SUM(header_order_amount) AS header_total
FROM workspace.retail_gold.fct_orders;

SELECT COUNT(*) AS lines, SUM(line_amount) AS line_total
FROM workspace.retail_gold.fct_sales;
```

Expected totals are 2,860.97 and 2,941.01. Continue with the [change exercise](incremental_processing.md) or the [manual Lakeflow job](orchestration.md).
