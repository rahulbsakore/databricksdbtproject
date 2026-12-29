# Dimensional model and reporting SQL

[Overview](../README.md) · [Field definitions](data_dictionary.md) · [Customer version rules](scd_type_2.md)

Two facts share customer and date dimensions. The product dimension applies only to lines. The diagram shows intended relationships. Missing dimension lookups remain visible through left joins and flags.

```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FCT_ORDERS : customer_key
    DIM_CUSTOMERS ||--o{ FCT_SALES : customer_key
    DIM_DATE ||--o{ FCT_ORDERS : date_key
    DIM_DATE ||--o{ FCT_SALES : date_key
    DIM_PRODUCTS ||--o{ FCT_SALES : product_key
    FCT_ORDERS {
        string order_key PK
        string order_id
        decimal header_order_amount
        decimal calculated_order_amount
    }
    FCT_SALES {
        string sales_key PK
        string order_item_id
        string order_id
        decimal line_amount
    }
```

`order_id` links transactions to the source and acts as a degenerate dimension. The order fact already holds the status, date key and measures needed at header grain. Joining a header to all its lines repeats the header amount. Aggregate lines to order grain first.

## What sold by month and category?

```sql
SELECT d.year_month, p.product_category,
       SUM(s.delivered_sales_amount) AS delivered_sales,
       SUM(s.pending_sales_amount) AS pending_sales,
       SUM(s.units_sold) AS delivered_units
FROM workspace.retail_gold.fct_sales s
JOIN workspace.retail_gold.dim_date d ON s.date_key = d.date_key
JOIN workspace.retail_gold.dim_products p ON s.product_key = p.product_key
GROUP BY d.year_month, p.product_category
ORDER BY d.year_month, delivered_sales DESC;
```

The month comes from the order date. A later delivery status changes the measure for that order month. Check missing dimension flags before using inner joins for totals.

## Which customers placed repeat orders?

```sql
SELECT c.customer_id, COUNT(*) AS delivered_orders,
       SUM(o.calculated_order_amount) AS delivered_value
FROM workspace.retail_gold.fct_orders o
JOIN workspace.retail_gold.dim_customers c ON o.customer_key = c.customer_key
WHERE o.is_delivered
GROUP BY c.customer_id
HAVING COUNT(*) > 1
ORDER BY delivered_value DESC;
```

Join on the version key, then group by the stable customer ID to combine activity across versions. Group by `country_code` instead to analyze the attributed country at order time, subject to the [historical assumption](scd_type_2.md).
