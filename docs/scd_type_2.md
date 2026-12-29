# Customer history and order attribution

[Snapshot configuration](../dbt_retail/snapshots/scd_customers.yml) · [Dimension SQL](../dbt_retail/models/marts/core/dim_customers.sql) · [Fact tests](data_quality.md)

## What a version means

The snapshot reads one staged row per `customer_id`. Its check strategy compares first name, last name, email and country code. A change closes the prior version and creates a new one. Missing source keys leave history open because hard deletes are ignored. A registration timestamp correction alone does not trigger a new version.

| Dimension field | Meaning |
|---|---|
| `customer_key` | Snapshot `dbt_scd_id` for this version |
| `customer_version` | Sequence per customer ordered by observed start and snapshot ID |
| `valid_from`, `valid_to` | Observation timestamps. An open version has a null end. |
| `is_current` | True when the version has no end |
| `last_updated_at` | Snapshot update metadata |
| `order_valid_from` | Registration date on the first version, observation date thereafter |
| `order_valid_to_exclusive` | First date excluded from the order lookup, null for the current version |

## Example

Suppose a customer registered in January 2024. The first snapshot observes US in December 2026. A later snapshot observes CA. The source does not say when the move occurred. For a July 2024 order, the model **assumes** US by extending the first observed version back to registration. This is inferred history. Keep that qualification in geographic reporting.

Both facts use this predicate, illustrated with the order summary alias.

```sql
ON os.customer_id = c.customer_id
AND os.order_date >= c.order_valid_from
AND (os.order_date < c.order_valid_to_exclusive
     OR c.order_valid_to_exclusive IS NULL)
```

An order on a change date uses the last observed version that day. Earlier versions observed and closed on the same day may have no eligible order dates. An order before registration has no match. A left join retains it for investigation.

## Exercise and verification

After capturing the original customers, send a newly named file with the original header and a single existing customer whose country changes from US to CA. Preserve their other fields. Run the pipeline and inspect the result.

```sql
SELECT customer_id, customer_version, country_code, is_current,
       valid_from, valid_to, order_valid_from, order_valid_to_exclusive
FROM workspace.retail_gold.dim_customers
WHERE customer_id = 'cust_001'
ORDER BY customer_version;
```

Expect one open version per customer. Changes between snapshot runs may be lost. Avoid deleting the snapshot table during a rebuild because the current staging view alone cannot reconstruct past observations.
