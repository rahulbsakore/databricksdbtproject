# Incident review and open issues

[Run report](execution_evidence.md) · [Checks](data_quality.md)

## Eleven missing registration timestamps

The first orchestration attempt shown in the [run report](execution_evidence.md) failed the required timestamp test in `stg_customers`. All 11 winning customer records used a slash-delimited timestamp such as `1/15/2024 10:00`. A standard cast returned null.

[Customer staging](../dbt_retail/models/staging/retail/stg_customers.sql) now tries the standard cast and then `TRY_TO_TIMESTAMP` with `M/d/yyyy H:mm`. The fallback parsed the observed batch. Keeping the required-field test means an unfamiliar format remains visible.

## Gold models landed under a prefixed schema

The original macro required a target named `dev`. The job used the expected base schema but produced `retail_silver_retail_gold` and targeted `retail_silver_retail_snapshots`. The revised [macro](../dbt_retail/macros/generate_schema_name.sql) checks the base schema, package and a list of permitted output schemas. The successful run wrote to `retail_gold` and `retail_snapshots`.

Use the [routing preview](orchestration.md) when changing environments. Inventory any earlier objects and downstream references before considering cleanup.

## Remaining risk in the second customer file

The local exercise file contains 13 rows for 11 IDs. It includes conflicting country values for `cust_001` and `cust_003`. Ingestion time, file modification time and filename can all tie within a file. Consequently, the latest-row rule can select either payload. A uniqueness test after deduplication cannot tell which country is correct.

For a controlled demo, send one row per changed customer in a new batch. For an upstream fix, request a stable change sequence or source event timestamp and quarantine unresolved conflicts. The [tie query](data_quality.md) is diagnostic. Automated quarantine is still pending.
