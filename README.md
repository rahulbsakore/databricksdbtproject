# Retail Analytics Lakehouse

**Databricks · dbt Core · Delta Lake · Unity Catalog · Lakeflow Jobs**

A retail order can have several line items, a changing delivery status and a customer who moves after checkout. This project turns four CSV feeds into two reporting tables that keep those distinctions intact. Use one to reconcile orders and the other to analyze sales by product, date and customer history.

[Run the project](docs/setup_guide.md) · [Explore the model](docs/dimensional_modeling.md) · [Review execution evidence](docs/execution_evidence.md) · [Read the design decisions](docs/design_decisions.md)

## Why two sales totals differ

The original 20 order headers total **2,860.97**. The 30 order lines total **2,941.01**. One order explains the entire **80.04** gap.

| Order | Header | Extended lines | Lines minus header |
|---|---:|---:|---:|
| `ord_007` | 312.50 | 392.54 | +80.04 |

The pipeline keeps both amounts. An analyst can investigate the difference without changing the source or guessing that it represents a discount. The data contains no discount, tax or currency fields. These figures cover all order statuses.

```sql
SELECT order_id, header_order_amount, calculated_order_amount, amount_difference
FROM workspace.retail_gold.fct_orders
WHERE amount_difference <> 0 OR is_missing_order_items
ORDER BY ABS(amount_difference) DESC;
```

## Architecture

```mermaid
flowchart LR
    A["CSV files<br/>Unity Catalog volume"] -->|COPY INTO| B["Bronze<br/>4 Delta tables"]
    B --> C["Silver<br/>4 staging views"]
    C --> D["3 intermediate views"]
    C --> S["Customer snapshot<br/>SCD Type 2"]
    S --> E["Gold<br/>3 dimensions"]
    C --> E
    E --> F["Gold<br/>2 facts"]
    D --> F
```

A manually triggered Lakeflow job runs [Bronze ingestion](ingestion/sql/02_load_bronze_tables.sql) followed by `dbt deps` and `dbt build`. Inside dbt, model references determine execution order. [Full lineage](docs/architecture.md)

| Reporting need | Implementation |
|---|---|
| Compare order headers with line totals | [fct_orders](dbt_retail/models/marts/core/fct_orders.sql) merges changed rows by order key. |
| Measure delivered and pending sales | [fct_sales](dbt_retail/models/marts/core/fct_sales.sql) uses the transaction price on each line. |
| Attribute orders to a historical customer version | [dim_customers](dbt_retail/models/marts/core/dim_customers.sql) exposes snapshot timestamps and date-based lookup bounds. |
| Compare product performance | [int_product_sales](dbt_retail/models/intermediate/int_product_sales.sql) ranks products and calculates weighted selling prices and category shares. |

## Verified run

The recorded Lakeflow run completed both tasks. **61 of 61 dbt resources passed**, including 12 models, one snapshot and 48 tests. The [run report](docs/execution_evidence.md) distinguishes the measured results from checks still to implement.

## Documentation

| Topic | Guides |
|---|---|
| Getting started | [Setup](docs/setup_guide.md) · [dbt commands](dbt_retail/README.md) · [Job configuration](docs/orchestration.md) |
| Data and reporting | [Source analysis](docs/source_data_analysis.md) · [Data dictionary](docs/data_dictionary.md) · [Star schema and reporting SQL](docs/dimensional_modeling.md) |
| Engineering | [Architecture](docs/architecture.md) · [Incremental processing](docs/incremental_processing.md) · [Customer history](docs/scd_type_2.md) |
| Reliability | [Quality checks](docs/data_quality.md) · [Design decisions](docs/design_decisions.md) · [Incident review](docs/lessons_learned.md) |

## Scope and next steps

This is a small portfolio dataset. The project demonstrates correctness checks and repeatable processing. It has no production-scale benchmark. Priorities include resolving conflicting records within a file, isolating CI schemas and adding automated Bronze checks. Scheduling, CI/CD and Power BI reporting remain future work.

## Credits

Built by **Rahul Sakore**. The [Anirvan Decodes tutorial](https://www.youtube.com/watch?v=tRwIDJvKSEY) and [sample data project](https://github.com/anirvandecodes/job-ready-dbt-databricks-data-engineering-project) provided the starting point. This repository documents the volume-based ingestion, historical customer lookups, order reconciliation and job troubleshooting implemented here.
