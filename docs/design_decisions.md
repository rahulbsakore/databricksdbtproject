# Design decisions and trade-offs

[Architecture](architecture.md) · [Incident review](lessons_learned.md)

| Decision | Reason | Trade-off or change trigger |
|---|---|---|
| Keep business fields as strings in Bronze | Preserve the input for diagnosis when parsing changes. | Conversion rules and tests must run downstream. File name and timestamps alone cannot always order events. |
| Use views for staging and intermediate models | Share logic across several consumers and inspect intermediate results directly. | Repeated scans can become expensive. Profile query history before materializing a frequently reused join. |
| Separate order and line facts | A single order can contain several products. The two grains prevent repeated header totals. | Analysts must select the correct fact. [Worked examples](dimensional_modeling.md) show both. |
| Merge orders and rebuild sales | Header updates can change every associated line without modifying line ingestion times. | Full sales refresh is practical for the sample. A larger incremental version would also track changed order IDs. |
| Keep product attributes current and customer versions historical | Current catalog price supports variance analysis. Customer geography needs an order-date lookup. | Catalog comparisons can change after repricing. Price history would require another effective-dated source. |
| Compare customer attributes in a snapshot | The feed lacks a reliable source update timestamp. | The observed time can differ from the business change time. [Lookup assumptions](scd_type_2.md) document the gap. |
| Route schemas by base schema and package | Local and managed dbt targets can have different names. | Two targets using the same catalog and base schema share output objects. Give CI its own namespace before running concurrent builds. |

## Example of an unresolved choice

The order header differs from the sum of its lines by 80.04 for `ord_007`. A report on booked header totals can use `header_order_amount`. A product sales report needs line-level transaction prices. Until the source supplies discount or adjustment information, preserve both and report the discrepancy separately. Assigning the difference to a product would invent an allocation rule.
