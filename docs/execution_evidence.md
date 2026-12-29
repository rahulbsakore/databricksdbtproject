# Execution evidence

[Job configuration](orchestration.md) · [Incident analysis](lessons_learned.md)

This is a transcription of two Databricks task logs from the development workspace. Durations are individual observations. The first run exposed a data issue. The next recorded successful run followed [the timestamp and schema fix](https://github.com/rahulbsakore/databricksdbtproject/commit/887bcf9).

| dbt result | Failed run | Successful run |
|---|---:|---:|
| Passed | 55 | 61 |
| Errors | 1 | 0 |
| Skipped | 5 | 0 |
| Warnings | 0 | 0 |
| Total | 61 | 61 |

The failing test was `not_null_stg_customers_customer_created_at` with 11 results. The customer snapshot, customer dimension, both facts and the fact grain test were skipped.

## Successful task graph

| Task | Status | Observed duration |
|---|---|---:|
| `load_bronze_tables` | Succeeded | 9 s |
| `dbt_build` | Succeeded | 1 min 18 s |

The dbt build itself reported 25.48 seconds within the second task. The task duration includes work outside that command.

```text
1 incremental model + 4 table models + 7 view models
1 snapshot + 48 data tests
PASS=61 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=61
```

The log shows `retail_snapshots.scd_customers`, `retail_gold.dim_customers`, `retail_gold.fct_orders` and `retail_gold.fct_sales` completing. The final `assert_customer_fact_grain` test passed.

## Reproduce the checks

Follow the [setup guide](setup_guide.md) and [job runbook](orchestration.md). Inspect the final command summary, then run the [manual checks](data_quality.md). A fresh download contains only the original four feeds. Later change batches and private workspace artifacts are excluded, so customer version counts and timings can differ.
