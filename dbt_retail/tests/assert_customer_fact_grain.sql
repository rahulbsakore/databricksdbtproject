-- Each order and order item must resolve to exactly one customer version.
SELECT 'orders' AS fact, order_id AS business_id
FROM {{ ref('fct_orders') }}
GROUP BY order_id
HAVING COUNT(*) <> 1 OR COUNT(customer_key) <> 1

UNION ALL

SELECT 'sales' AS fact, order_item_id AS business_id
FROM {{ ref('fct_sales') }}
GROUP BY order_item_id
HAVING COUNT(*) <> 1 OR COUNT(customer_key) <> 1
