# Source Data Analysis

## 1. Overview

The retail analytics pipeline uses four initial source
datasets representing customers, products, orders
and order line items.

The initial datasets are sourced from the referenced
dbt and Databricks learning project.

[Source Repository](https://github.com/anirvandecodes/job-ready-dbt-databricks-data-engineering-project)

## 2. Source Inventory

These counts and key expectations describe the original files. Later customer and order batches can repeat business IDs. See the [current data dictionary](data_dictionary.md) and [enforced tests](data_quality.md) for implemented behavior.

| Dataset | Records | Primary Key | Grain |
|---------|---------|-------------|-------|
| raw_customers | 10 | customer_id | One row per customer |
| raw_products | 10 | product_id | One row per product |
| raw_orders | 20 | order_id | One row per order |
| raw_order_items | 30 | order_item_id | One row per order line |

## 3. Data Dictionary

### Customers

- **Source File** — `raw_customers.csv`
- **Business Purpose** — Maintain customer information.
- **Grain** — One record per customer.
- **Primary Key** — `customer_id`
- **Source Record Count** — 10
- **Data Classification** — Master Data
- **Target Model** — `stg_customers`

| Column | Target Data Type | Key Type | Nullable | Description | Validation Rule |
|---|---|---|---|---|---|
| customer_id | STRING | PK | No | Unique customer identifier | Unique, non-null and non-empty |
| first_name | STRING | - | No | Customer first name | Non-null and non-empty |
| last_name | STRING | - | Yes | Customer last name | Flag missing values |
| email | STRING | - | No | Customer email address | Validate email format |
| country | STRING | - | No | Customer country code | Validate country code |
| created_at | TIMESTAMP | - | No | Account creation timestamp | Valid timestamp |

#### Transformation Requirements

- Remove leading and trailing whitespace.
- Standardize email addresses to lowercase.
- Standardize country codes to uppercase.
- Convert created_at to TIMESTAMP.
- Identify duplicate customer identifiers.
- Protect personally identifiable information (PII).


### Products
- **Source File** — `raw_products.csv`
- **Business Purpose** — Maintain product catalog information.
- **Grain** — One record per product.
- **Primary Key** — `product_id`
- **Source Record Count** — 10
- **Data Classification** — Master Data
- **Target Model** — `stg_products`

| Column | Target Data Type | Key Type | Nullable | Description | Validation Rule |
|---|---|---|---|---|---|
| product_id | STRING | PK | No | Unique product identifier | Unique, non-null and non-empty |
| product_name | STRING | - | No | Name of the product | Non-null and non-empty |
| category | STRING | - | No | Product category classification | Validate against approved categories |
| price | DECIMAL(12,2) | - | No | Current product catalog price | Must be greater than or equal to zero |

#### Transformation Requirements

- Remove leading and trailing whitespace.
- Standardize product category values.
- Convert price to DECIMAL(12,2).
- Identify duplicate product identifiers.
- Flag invalid or negative product prices.

#### Business Considerations

- Product catalog prices may change over time.
- Historical transaction prices should be preserved.
- Product cost information is currently unavailable.
- Profitability analysis requires additional cost data.

#### Observed Product Categories

- Electronics
- Home
- Office

---

### Orders

- **Source File** — `raw_orders.csv`
- **Business Purpose** — Capture customer order transactions.
- **Grain** — One record per order.
- **Primary Key** — `order_id`
- **Foreign Key** — `customer_id`
- **Source Record Count** — 20
- **Data Classification** — Transactional Data
- **Target Model** — `stg_orders`

| Column | Target Data Type | Key Type | Nullable | Description | Validation Rule |
|---|---|---|---|---|---|
| order_id | STRING | PK | No | Unique order identifier | Unique, non-null and non-empty |
| customer_id | STRING | FK | No | Customer who placed the order | Must reference an existing customer |
| order_date | DATE | - | No | Date when the order was placed | Valid date and not in the future |
| status | STRING | - | No | Current order lifecycle status | Must belong to accepted status values |
| total_amount | DECIMAL(12,2) | - | No | Total order amount recorded by the source system | Non-negative and subject to reconciliation |

#### Transformation Requirements

- Remove leading and trailing whitespace.
- Standardize order status to lowercase.
- Convert order_date to DATE.
- Convert total_amount to DECIMAL(12,2).
- Identify duplicate order identifiers.
- Validate customer referential integrity.
- Flag orders placed before customer registration.
- Reconcile order header amounts against order line totals.

#### Order Status Definitions

| Status | Description |
|---|---|
| processing | Order received and awaiting fulfillment |
| shipped | Order dispatched to the customer |
| delivered | Order delivered to the customer |
| cancelled | Order cancelled before completion |

The cancelled status is included as a proposed future
business requirement and is currently absent from the
source dataset.

### Order Items

- **Source File** — `raw_order_items.csv`
- **Business Purpose** — Capture individual products purchased within an order.
- **Grain** — One record per order line.
- **Primary Key** — `order_item_id`
- **Foreign Keys** — `order_id`, `product_id`
- **Source Record Count** — 30
- **Data Classification** — Transactional Data
- **Target Model** — `stg_order_items`

| Column | Target Data Type | Key Type | Nullable | Description | Validation Rule |
|---|---|---|---|---|---|
| order_item_id | STRING | PK | No | Unique order line identifier | Unique, non-null and non-empty |
| order_id | STRING | FK | No | Associated order identifier | Must reference an existing order |
| product_id | STRING | FK | No | Product purchased in the order | Must reference an existing product |
| quantity | INT | - | No | Number of product units purchased | Must be a positive integer |
| unit_price | DECIMAL(12,2) | - | No | Selling price per unit at transaction time | Must be greater than or equal to zero |

#### Foreign Key Relationships

| Foreign Key | Referenced Dataset | Referenced Column |
|---|---|---|
| order_id | raw_orders | order_id |
| product_id | raw_products | product_id |

#### Transformation Requirements

- Remove leading and trailing whitespace.
- Convert quantity to INT.
- Convert unit_price to DECIMAL(12,2).
- Identify duplicate order line identifiers.
- Validate order and product referential integrity.
- Flag zero or negative quantities.
- Calculate transaction line amounts.
- Identify transaction and catalog price variances.


## 4. Entity Relationships

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : includes

    CUSTOMERS {
        string customer_id PK
        string first_name
        string last_name
        string email
        string country
        timestamp created_at
    }

    ORDERS {
        string order_id PK
        string customer_id FK
        date order_date
        string status
        decimal total_amount
    }

    ORDER_ITEMS {
        string order_item_id PK
        string order_id FK
        string product_id FK
        int quantity
        decimal unit_price
    }

    PRODUCTS {
        string product_id PK
        string product_name
        string category
        decimal price
    }
```
## 5. Data Quality Observations
### 5.1 Product Price Variance

The product prod_003 has a catalog price of 78.00.
However, the transaction price for ord_001 is 50.01.

Possible explanations include promotional pricing,
historical price changes or source data inconsistencies.

#### Business Impact

Using current catalog prices for historical transactions
could produce inaccurate sales reporting.

#### Proposed Handling

Use the transaction-level unit_price when calculating
historical line sales.

Retain the catalog price for price variance analysis.

### 5.2 Order Amount Reconciliation

A discrepancy was identified for order ord_007.

| Metric | Amount |
|---|---:|
| Order Header Amount | 312.50 |
| Calculated Line Amount | 392.54 |
| Difference | 80.04 |

#### Business Impact

Inconsistent order totals may result in conflicting
sales figures across reports.

#### Proposed Handling

- Preserve the original source values.
- Calculate order totals from individual order lines.
- Compare calculated totals with order header amounts.
- Flag discrepancies for investigation.
- Investigate potential discounts or adjustments.

## 6. Business Rules and Assumptions


The following rules are proposed for this portfolio
project and will be validated during development.

### 6.1 Sales Calculation

- Historical line sales are calculated using quantity
  multiplied by transaction unit price.
- Catalog prices are retained for comparison.
- Order header amounts are preserved for reconciliation.
- Unexplained discrepancies are flagged for investigation.

### 6.2 Order Status

| Status | Included in Delivered Sales |
|---|---|
| delivered | Yes |
| shipped | No |
| processing | No |
| cancelled | No |

### 6.3 Customer Data

- Each customer should have a unique customer identifier.
- Customer changes are tracked using [SCD Type 2](scd_type_2.md).
- Customer names and email addresses are classified as PII.

### 6.4 Data Quality

- Primary keys must be unique and non-null.
- Foreign keys must reference valid parent records.
- Order item quantities must be positive.
- Product and transaction prices must be non-negative.
- Invalid records should be flagged for investigation.

### 6.5 Currency Assumption

The source datasets do not contain a currency column.

For the initial implementation, all monetary amounts
are assumed to be USD for analytical purposes.

Multi-currency support is planned as a future enhancement.

## 7. Initial sample limitations

| Limitation | Impact | Proposed enhancement |
|---|---|---|
| Only 10 customers | Limited customer analysis | Generate synthetic customers |
| Only 20 orders | Limited KPI analysis | Generate additional transactions |
| Approximately six weeks of orders | Limited trend analysis | Generate 2–3 years of history |
| No product cost | Cannot calculate gross profit | Introduce product costs |
| No returns | Cannot calculate return rates | Add returns dataset |
| No payments | Cannot reconcile payments | Add payments dataset |
| No stores | Limited regional analysis | Add stores dataset |
| No modification timestamps | Difficult incremental processing | Introduce `updated_at` |
| No currency column | Ambiguous international sales | Define currency assumptions |
| No explicit discounts | Unexplained price differences | Introduce discount information |

## 8. Future Enhancements
| Dataset | Proposed target volume |
|---|---:|
| Customers | 10,000 |
| Products | 500 |
| Orders | 100,000 |
| Order Items | 250,000+ |
| Payments | 100,000+ |
| Returns | 5,000–10,000 |
| Stores | 25 |
