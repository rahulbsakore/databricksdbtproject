# Architecture and lineage

[Overview](../README.md) · [Setup](setup_guide.md) · [Job runbook](orchestration.md)

All objects use the `workspace` catalog. Files arrive in `retail_landing.retail_files`. Each input directory maps to a separate Bronze table. The SQL warehouse executes both ingestion and compiled dbt SQL.

```mermaid
flowchart TD
    RC[raw_customers] --> C[stg_customers]
    RP[raw_products] --> P[stg_products]
    RO[raw_orders] --> O[stg_orders]
    RI[raw_order_items] --> I[stg_order_items]
    C --> S[scd_customers] --> DC[dim_customers]
    P --> DP[dim_products]
    P --> L[int_order_details]
    O --> L
    I --> L
    L --> A[int_order_summary]
    O --> A
    L --> R[int_product_sales]
    P --> R
    A --> FO[fct_orders]
    L --> FS[fct_sales]
    DC --> FO
    DC --> FS
    DP --> FS
    DD[dim_date] --> FO
    DD --> FS
```

The diagram shows model inputs. Relationship tests add validation dependencies. The date dimension comes from project variables. Product rankings are a separate analytical output.

| Schema | Contents | Refresh behavior |
|---|---|---|
| `retail_landing` | Managed volume | Upload new, uniquely named batches |
| `retail_bronze` | Four Delta tables | Append previously unloaded files and ingestion metadata |
| `retail_silver` | Four staging and three intermediate views | Read underlying data at query time |
| `retail_snapshots` | Customer history | Close and insert versions on observed changes |
| `retail_gold` | Three dimensions and two facts | Replace tables except the incremental orders merge |

## Trace a change

After a new delivered status arrives, `stg_orders` selects the most recent header. The order details view attaches the status to each line. The summary groups the lines for comparison to the header. The next build updates the order fact and rebuilds the sales fact. A status change can move an amount between pending and delivered sales without changing total line value.

Views can show a newer batch than Gold while a run is in progress. Check the [last successful build](execution_evidence.md) before comparing layers.
