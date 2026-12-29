# Incremental ingestion and order updates

[Overview](../README.md) · [Change history](scd_type_2.md) · [Test coverage](data_quality.md)

## Three separate decisions

1. **Which files are new?** [COPY INTO](../ingestion/sql/02_load_bronze_tables.sql) skips files already loaded into the target. Send corrections under a new filename. Renaming an old file can replay its rows.
2. **Which record wins?** [Orders](../dbt_retail/models/staging/retail/stg_orders.sql) and [customers](../dbt_retail/models/staging/retail/stg_customers.sql) partition by trimmed business ID and select one row ordered by ingestion time, file modification time and filename, all descending. The timestamps describe arrival. A late file can overwrite newer business information.
3. **Which orders need writing?** [fct_orders](../dbt_retail/models/marts/core/fct_orders.sql) builds the full result when the target is absent. Later runs compare the final projection with the existing table using `EXCEPT`. Delta merges the remaining rows on `order_key`. An ingestion timestamp change alone can trigger an update.

The merge limits writes while the comparison still scans the candidate data. Column order must match across `EXCEPT`. Schema changes fail explicitly. Removal from the source alone does not delete target orders. The [sales fact](../dbt_retail/models/marts/core/fct_sales.sql) rebuilds fully so it reflects header changes even when no item file arrives.

## Reproduce a status change

Use an isolated copy after the [initial load](setup_guide.md). Record the current status and pending sales for `ord_018`. Create a new file under the volume's `orders/` folder named `orders_demo_002.csv` with this example row.

```csv
order_id,customer_id,order_date,status,total_amount
ord_018,cust_007,2024-07-12,delivered,95.00
```

Run the [job](orchestration.md), then check the order and line measures.

```sql
SELECT o.order_id, o.order_status, o.header_order_amount,
       s.delivered_value, s.pending_value
FROM workspace.retail_gold.fct_orders o
JOIN (
    SELECT order_id, SUM(delivered_sales_amount) AS delivered_value,
           SUM(pending_sales_amount) AS pending_value
    FROM workspace.retail_gold.fct_sales
    GROUP BY order_id
) s ON o.order_id = s.order_id
WHERE o.order_id = 'ord_018';
```

Starting from the original shipped order, 95.00 moves from pending to delivered. The original 20 orders remain 20 in Gold. Run again with the same files and compare Bronze counts and latest timestamps using the [diagnostic query](data_quality.md).
