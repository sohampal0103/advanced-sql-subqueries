# Task 6: Subqueries and Nested Queries

This deliverable provides a complete SQL script demonstrating scalar subqueries, correlated subqueries, IN/EXISTS, nested queries, and FROM-derived tables. The script is written to be portable for both SQLite (DB Browser for SQLite) and MySQL (MySQL Workbench).

## Files

- `sql/task6_subqueries.sql` — Schema, seed data, and 12 example queries covering the required patterns.

## What the examples cover

- Scalar subqueries in SELECT and WHERE
- Correlated subqueries with EXISTS / NOT EXISTS
- IN and NOT IN patterns (with NULL-safety note)
- Nested queries (EXISTS within EXISTS)
- FROM-derived tables and window functions
- Relational division using double NOT EXISTS ("for all" logic)

## How to run

### SQLite (DB Browser for SQLite)

1. Open DB Browser for SQLite.
2. Create or open a database file (e.g., `task6.db`).
3. Go to the "Execute SQL" tab.
4. Paste the contents of `sql/task6_subqueries.sql` and execute.
5. Run each labeled query block to view results.

Notes for SQLite:
- Requires SQLite 3.25+ for window functions (ROW_NUMBER, PERCENT_RANK). DB Browser usually bundles a recent SQLite. If your version is older, see the fallback below.

### MySQL (Workbench)

1. Open MySQL Workbench and connect to a server.
2. Create a schema (database), e.g., `CREATE DATABASE task6; USE task6;`.
3. Paste the contents of `sql/task6_subqueries.sql` and execute.
4. Run each labeled query block to view results.

Notes for MySQL:
- Uses window functions (available since MySQL 8.0). If you're on MySQL 5.7, see the fallback below.
- DECIMAL, VARCHAR, and DATE types are compatible as defined.

## Fallbacks for older engines (optional)

- Example 8 (top-priced per category) without ROW_NUMBER:

  Replace the derived table with a correlated MAX:

  SELECT p.category, p.product_id, p.name, p.price
  FROM products p
  WHERE p.price = (
    SELECT MAX(p2.price) FROM products p2 WHERE p2.category = p.category
  );

- Example 12 (median approximation) without window functions:

  Many engines don’t have MEDIAN. A simple portable alternative is to select orders with total >= average total:

  SELECT DISTINCT e.emp_id, e.name
  FROM employees e
  JOIN orders o ON o.employee_id = e.emp_id
  WHERE (
    SELECT SUM(oi.quantity * oi.unit_price) FROM order_items oi WHERE oi.order_id = o.order_id
  ) >= (
    SELECT AVG(tot) FROM (
      SELECT SUM(oi2.quantity * oi2.unit_price) AS tot
      FROM orders o2 JOIN order_items oi2 ON oi2.order_id = o2.order_id
      GROUP BY o2.order_id
    ) x
  );

## Acceptance checklist

- [x] Scalar and correlated subqueries demonstrated
- [x] IN, EXISTS, = with subqueries
- [x] Nested queries and FROM-derived tables
- [x] Portable between SQLite and MySQL (with noted fallbacks)

If you want this split into separate sections per topic or augmented with exercises, let me know and I can add those too.