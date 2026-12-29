# Lakeflow Jobs runbook

[Setup](setup_guide.md) · [Successful run](execution_evidence.md) · [Troubleshooting](lessons_learned.md)

The job `retail_lakehouse_pipeline` is configured in the Databricks UI. Cloning this repository retrieves the SQL and dbt code. Recreate the job once per workspace.

```mermaid
flowchart LR
    M[Manual trigger] --> B[load_bronze_tables]
    B -->|All succeeded| D[dbt_build]
    D --> T[Inspect dbt results]
```

## Configure the job

Connect a GitHub credential with repository read access. Create a job in Jobs & Pipelines. Set the Git source to `https://github.com/rahulbsakore/databricksdbtproject.git` on branch `main` or use your own fork. The run identity needs warehouse access, volume read access and the required table and schema permissions.

| Setting | First task | Second task |
|---|---|---|
| Name | `load_bronze_tables` | `dbt_build` |
| Type | SQL file | dbt |
| Git path | `ingestion/sql/02_load_bronze_tables.sql` | Project directory `dbt_retail` |
| Warehouse | Serverless Starter Warehouse | Same warehouse |
| Dependency | None | First task, All succeeded |

Set the dbt warehouse catalog to `workspace` and schema to `retail_silver`. Use serverless CLI compute. To align with the local adapter, pin `dbt-databricks==1.13.2` in the job environment. The warehouse executes SQL while the CLI environment runs dbt. Configure these as separate command entries.

```sh
dbt deps
dbt build
```

For a routing preview replace only the second command with `dbt ls --resource-type model snapshot --output json --output-keys name database schema`. The ingestion task still runs. Restore `dbt build` for transformation runs.

## Operate and recover

1. Select **Run now** and inspect the run's Git revision and task graph.
2. Read the final dbt totals. Confirm targets in [lineage](architecture.md). A successful listing alone does not build tables.
3. For a failed test, find the first error, inspect input values and distinguish skipped descendants from additional failures. Some independent tables may already have been written.
4. After a code fix reaches GitHub, start a new run and check the revision again. For unchanged files inspect [replay checks](data_quality.md).

The documented job is triggered manually. Custom retries, scheduled triggers, alerts and a separate blocking Bronze validation task are deferred.
