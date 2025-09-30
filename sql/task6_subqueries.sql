-- Task 6: Subqueries and Nested Queries
-- Portable SQL targeting SQLite and MySQL
-- Schema + seed data + a suite of subquery examples (scalar, correlated, IN, EXISTS, nested, FROM-derived)

-- ===== Setup: drop if exists (safe for MySQL; SQLite ignores DROP TABLE ... IF EXISTS too) =====
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS customers;

-- ===== Schema =====
CREATE TABLE departments (
  dept_id INTEGER PRIMARY KEY,
  name VARCHAR(100) NOT NULL
);

CREATE TABLE employees (
  emp_id INTEGER PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  dept_id INTEGER,
  salary DECIMAL(10,2),
  manager_id INTEGER,
  FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE customers (
  customer_id INTEGER PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  city VARCHAR(100)
);

CREATE TABLE products (
  product_id INTEGER PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  category VARCHAR(50),
  price DECIMAL(10,2) NOT NULL
);

CREATE TABLE orders (
  order_id INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL,
  order_date DATE NOT NULL,
  employee_id INTEGER,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
  FOREIGN KEY (employee_id) REFERENCES employees(emp_id)
);

CREATE TABLE order_items (
  order_item_id INTEGER PRIMARY KEY,
  order_id INTEGER NOT NULL,
  product_id INTEGER NOT NULL,
  quantity INTEGER NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (order_id) REFERENCES orders(order_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- ===== Seed Data =====
INSERT INTO departments (dept_id, name) VALUES
  (1, 'Sales'),
  (2, 'Engineering'),
  (3, 'HR');

INSERT INTO employees (emp_id, name, dept_id, salary, manager_id) VALUES
  (101, 'Alice', 1, 70000, NULL),
  (102, 'Bob', 1, 55000, 101),
  (103, 'Carol', 2, 90000, NULL),
  (104, 'Dan', 2, 80000, 103),
  (105, 'Eve', 3, 60000, NULL);

INSERT INTO customers (customer_id, name, city) VALUES
  (1, 'Acme Corp', 'New York'),
  (2, 'Globex', 'Chicago'),
  (3, 'Initech', 'San Francisco'),
  (4, 'Umbrella', 'New York');

INSERT INTO products (product_id, name, category, price) VALUES
  (10, 'Laptop', 'Electronics', 1200.00),
  (11, 'Mouse', 'Electronics', 25.00),
  (12, 'Desk', 'Furniture', 200.00),
  (13, 'Chair', 'Furniture', 150.00);

INSERT INTO orders (order_id, customer_id, order_date, employee_id) VALUES
  (1000, 1, '2024-01-05', 101),
  (1001, 2, '2024-02-10', 102),
  (1002, 1, '2024-03-15', 104),
  (1003, 3, '2024-03-20', 101);

INSERT INTO order_items (order_item_id, order_id, product_id, quantity, unit_price) VALUES
  (1, 1000, 10, 1, 1200.00),
  (2, 1000, 11, 2, 25.00),
  (3, 1001, 12, 5, 190.00), -- discounted price
  (4, 1002, 13, 4, 150.00),
  (5, 1003, 11, 10, 25.00);

-- ============================================================================
-- Subquery Examples
-- Each example is labeled and demonstrates the requested patterns.
-- ============================================================================

-- 1) Scalar subquery in SELECT: each employee vs. company average salary
SELECT
  e.emp_id,
  e.name,
  e.salary,
  (SELECT AVG(salary) FROM employees) AS company_avg_salary,
  e.salary - (SELECT AVG(salary) FROM employees) AS diff_from_avg
FROM employees e;

-- 2) Scalar subquery in WHERE with = : employees earning above their department average
SELECT emp_id, name, dept_id, salary
FROM employees e
WHERE salary > (
  SELECT AVG(salary)
  FROM employees
  WHERE dept_id = e.dept_id
);

-- 3) IN subquery: customers who have placed at least one order
SELECT c.customer_id, c.name
FROM customers c
WHERE c.customer_id IN (
  SELECT DISTINCT o.customer_id
  FROM orders o
);

-- 4) NOT IN subquery: products never ordered (note: avoid NULLs in subquery)
SELECT p.product_id, p.name
FROM products p
WHERE p.product_id NOT IN (
  SELECT oi.product_id
  FROM order_items oi
);

-- 5) EXISTS (correlated): departments that have at least one employee
SELECT d.dept_id, d.name
FROM departments d
WHERE EXISTS (
  SELECT 1
  FROM employees e
  WHERE e.dept_id = d.dept_id
);

-- 6) NOT EXISTS (correlated): customers with no orders
SELECT c.customer_id, c.name
FROM customers c
WHERE NOT EXISTS (
  SELECT 1
  FROM orders o
  WHERE o.customer_id = c.customer_id
);

-- 7) Correlated subquery with aggregation: orders whose total exceeds overall average order total
-- First compute order totals via correlated subquery
SELECT o.order_id,
       (SELECT SUM(oi.quantity * oi.unit_price)
        FROM order_items oi
        WHERE oi.order_id = o.order_id) AS order_total
FROM orders o
WHERE (SELECT SUM(oi2.quantity * oi2.unit_price)
       FROM order_items oi2
       WHERE oi2.order_id = o.order_id)
      > (
         SELECT AVG(t.order_total)
         FROM (
           SELECT SUM(oi3.quantity * oi3.unit_price) AS order_total
           FROM orders o3
           JOIN order_items oi3 ON oi3.order_id = o3.order_id
           GROUP BY o3.order_id
         ) t
       );

-- 8) FROM-derived table (subquery as a table): top-priced product per category
SELECT x.category, x.product_id, x.name, x.price
FROM (
  SELECT p.*, 
         ROW_NUMBER() OVER (PARTITION BY category ORDER BY price DESC) AS rn
  FROM products p
) x
WHERE x.rn = 1;
-- Note: SQLite supports ROW_NUMBER() since 3.25+. For older SQLite, replace with correlated MAX subquery.

-- 9) Nested subqueries with EXISTS: employees managing someone who handled an order for a NYC customer
SELECT DISTINCT m.emp_id, m.name
FROM employees m
WHERE EXISTS (
  SELECT 1
  FROM employees r
  WHERE r.manager_id = m.emp_id
    AND EXISTS (
      SELECT 1
      FROM orders o
      JOIN customers c ON c.customer_id = o.customer_id
      WHERE o.employee_id = r.emp_id
        AND c.city = 'New York'
    )
);

-- 10) Double NOT EXISTS (relational division): customers who have ordered ALL Electronics products
-- If no products in that category, every customer trivially qualifies; our data has at least one.
SELECT c.customer_id, c.name
FROM customers c
WHERE NOT EXISTS (
  SELECT 1
  FROM products p
  WHERE p.category = 'Electronics'
    AND NOT EXISTS (
      SELECT 1
      FROM orders o
      JOIN order_items oi ON oi.order_id = o.order_id
      WHERE o.customer_id = c.customer_id
        AND oi.product_id = p.product_id
    )
);

-- 11) Scalar subquery returning a constant: the most expensive product name for reference
SELECT (
  SELECT name
  FROM products
  ORDER BY price DESC, product_id
  LIMIT 1
) AS most_expensive_product;

-- 12) Using IN with a nested aggregation subquery: employees who handled orders above the median order total
-- SQLite lacks MEDIAN aggregate, so we approximate median by taking the middle after ordering (works for odd count); portable demo uses 50th percentile via window ranking.
-- For portability, compute order totals, then pick totals >= percentile 50 using window function
WITH order_totals AS (
  SELECT o.order_id, SUM(oi.quantity * oi.unit_price) AS total
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  GROUP BY o.order_id
), ranked AS (
  SELECT order_id, total,
         PERCENT_RANK() OVER (ORDER BY total) AS pr
  FROM order_totals
)
SELECT DISTINCT e.emp_id, e.name
FROM employees e
JOIN orders o ON o.employee_id = e.emp_id
WHERE o.order_id IN (
  SELECT order_id FROM ranked WHERE pr >= 0.5
);

-- End of script
