# Reporting data dictionary

[Source fields and target types](source_data_analysis.md) · [Reporting queries](dimensional_modeling.md) · [Core SQL](../dbt_retail/models/marts/core)

Prices and quantities originate as strings in Bronze. Staging casts quantities to integers and unit prices to `DECIMAL(12,2)`. A line extension uses `DECIMAL(24,2)`. Amounts assume one currency. The sample has no currency code.

## Shared keys and measures

| Field | Definition |
|---|---|
| `customer_key` | Snapshot version identifier. One customer can have many keys. |
| `date_key` | Integer order date in YYYYMMDD format. |
| `order_id` | Source order identifier. Repeats across lines. |
| `order_status` | Latest selected header status in lowercase. |
| `is_delivered`, `is_pending`, `is_cancelled` | Delivered, processing or shipped, and cancelled respectively. |
| `has_missing_dimension` | At least one required dimension key failed to resolve. |
| `_ingested_at` | Bronze ingestion time for the header in orders or the line in sales. |

## fct_orders · one row per order

| Field | Definition |
|---|---|
| `order_key` | Surrogate key generated from `order_id` and used for the merge. |
| `order_line_count`, `distinct_product_count`, `total_units` | Counts of lines and distinct products, plus the sum of quantity. Missing aggregates default to zero. |
| `header_order_amount` | Reported source order total. |
| `calculated_order_amount` | Sum of line extensions. Can be null when lines are absent. |
| `amount_difference` | Calculated amount minus header. Positive means the lines exceed the header. |
| `is_missing_order_items` | Header has no matching line aggregate. |

## fct_sales · one row per order item

| Field | Definition |
|---|---|
| `sales_key`, `order_item_id` | Generated line key and source line identifier. |
| `product_key` | Product dimension lookup by product ID. |
| `quantity`, `unit_price`, `line_amount` | Units, transaction price and their product. |
| `delivered_sales_amount`, `pending_sales_amount`, `cancelled_amount` | Line value in the applicable status bucket, zero otherwise. |
| `units_sold` | Quantity on delivered lines, zero otherwise. |
| `unit_price_variance`, `total_price_variance` | Transaction price minus current catalog price, then multiplied by quantity for the total. |
| `_source_file` | Filename from the order item record. |

## Dimensions

| Model | Fields and interpretation |
|---|---|
| `dim_customers` | `customer_id` identifies a person. Names and `country_code` belong to a version. `customer_created_at` supplies registration date, month and year. [Version fields](scd_type_2.md) govern lookup. |
| `dim_products` | `product_id` maps to a generated `product_key`. `product_name`, `product_category` and `catalog_price` reflect current attributes. |
| `dim_date` | `calendar_date`, calendar periods, week and day fields, weekend and month-end flags, and fiscal periods. Default range is 2024–2026 inclusive. April starts the fiscal year, labeled by ending year. |

## Product measures

[int_product_sales](../dbt_retail/models/intermediate/int_product_sales.sql) includes products without orders. `average_selling_price` divides delivered sales by delivered units. `avg_sales_per_order` uses delivered product orders. Zero denominators return null. `sales_rank` and `category_sales_rank` use dense ranks by delivered sales. Product-level distinct customer and order counts overlap across products.
