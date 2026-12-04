-- =====================================================================
-- Salary ranking problems: second highest, Nth highest, highest per
-- department, top three per department
-- =====================================================================
-- LeetCode 176  Second Highest Salary
-- LeetCode 177  Nth Highest Salary
-- LeetCode 184  Department Highest Salary
-- LeetCode 185  Department Top Three Salaries
--
-- Dialect: standard SQL with window functions. Tested on DuckDB, written to
-- run on PostgreSQL and MySQL 8+. Each problem below rebuilds the tables it
-- needs, so the file runs top to bottom.
--
-- The idea behind all four:
--   1. Rank the rows with DENSE_RANK(), highest salary first.
--   2. Keep the rows whose rank is the one the question asks for.
-- For the department questions, PARTITION BY departmentId restarts the
-- ranking inside each department.
--
-- Why DENSE_RANK and not ROW_NUMBER or RANK? Take the salaries 300, 300, 200:
--
--   salary   ROW_NUMBER   RANK   DENSE_RANK
--   300          1          1        1
--   300          2          1        1
--   200          3          3        2
--
-- The second highest salary is 200. ROW_NUMBER would call the second 300
-- "number 2", and RANK jumps from 1 to 3 after the tie. Only DENSE_RANK gives
-- 200 a rank of 2.
-- =====================================================================


-- =====================================================================
-- 176. Second Highest Salary
-- =====================================================================
-- Table Employee(id, salary). Return the second highest distinct salary as
-- SecondHighestSalary, or NULL if there is no second highest.

DROP TABLE IF EXISTS employee;
CREATE TABLE employee (id INT, salary INT);
INSERT INTO employee VALUES (1, 100), (2, 200), (3, 300);

-- Expected: 200

-- Version 1: DENSE_RANK, then pick rank 2
-- MAX is there on purpose. If there is no second highest salary, MAX over
-- zero rows still returns one row holding NULL, which is what the problem
-- wants. A plain "SELECT salary ... WHERE rnk = 2" would return no rows at
-- all, and two rows if the second highest salary appears twice.
WITH ranked AS (
    SELECT salary,
           DENSE_RANK() OVER (ORDER BY salary DESC) AS rnk
    FROM employee
)
SELECT MAX(salary) AS SecondHighestSalary
FROM ranked
WHERE rnk = 2;

-- Version 2: the biggest salary that is smaller than the biggest salary
-- No window function. Also returns NULL when there is no second highest.
SELECT MAX(salary) AS SecondHighestSalary
FROM employee
WHERE salary < (SELECT MAX(salary) FROM employee);


-- =====================================================================
-- 177. Nth Highest Salary
-- =====================================================================
-- Same table. Return the Nth highest distinct salary, or NULL if there are
-- fewer than N distinct salaries. LeetCode wraps this in a function that
-- takes N. Here N is written as 2 so the file runs as plain SQL, and
-- changing that one number answers any other N.

-- Expected for N = 2: 200

-- Version 1: DENSE_RANK, then pick rank N
SELECT MAX(salary) AS getNthHighestSalary
FROM (
    SELECT salary,
           DENSE_RANK() OVER (ORDER BY salary DESC) AS rnk
    FROM employee
) AS ranked
WHERE rnk = 2;                       -- N

-- Version 2: skip the first N - 1 distinct salaries with OFFSET
-- The outer SELECT turns "no row" into NULL.
SELECT (SELECT DISTINCT salary
        FROM employee
        ORDER BY salary DESC
        LIMIT 1 OFFSET 1)            -- N - 1
       AS getNthHighestSalary;


-- =====================================================================
-- 185. Department Top Three Salaries
-- =====================================================================
-- Tables Employee(id, name, salary, departmentId) and Department(id, name).
-- A high earner is someone whose salary is among the top three DISTINCT
-- salaries in their department. Return Department, Employee, Salary.

DROP TABLE IF EXISTS employee;
DROP TABLE IF EXISTS department;
CREATE TABLE employee (id INT, name VARCHAR(50), salary INT, departmentId INT);
CREATE TABLE department (id INT, name VARCHAR(50));

INSERT INTO employee VALUES
    (1, 'Joe',   85000, 1),
    (2, 'Henry', 80000, 2),
    (3, 'Sam',   60000, 2),
    (4, 'Max',   90000, 1),
    (5, 'Janet', 69000, 1),
    (6, 'Randy', 85000, 1),    -- ties with Joe, so both are rank 2
    (7, 'Will',  70000, 1);

INSERT INTO department VALUES (1, 'IT'), (2, 'Sales');

-- Expected (Janet, rank 4 in IT, is left out):
--   IT     Max    90000
--   IT     Joe    85000
--   IT     Randy  85000
--   IT     Will   70000
--   Sales  Henry  80000
--   Sales  Sam    60000

-- Version 1: DENSE_RANK per department, keep ranks 1 to 3
-- "Top three" means rank <= 3. Filtering on rank = 3 would return only the
-- people at third place.
WITH ranked AS (
    SELECT departmentId, name, salary,
           DENSE_RANK() OVER (PARTITION BY departmentId
                              ORDER BY salary DESC) AS rnk
    FROM employee
)
SELECT d.name AS Department,
       r.name AS Employee,
       r.salary AS Salary
FROM ranked r
JOIN department d ON d.id = r.departmentId
WHERE r.rnk <= 3
ORDER BY d.name, r.salary DESC, r.name;

-- Version 2: count how many distinct salaries in the department are higher
-- Fewer than 3 higher distinct salaries means the person is in the top three.
-- Reads well but runs the subquery once per employee.
SELECT d.name AS Department,
       e.name AS Employee,
       e.salary AS Salary
FROM employee e
JOIN department d ON d.id = e.departmentId
WHERE (SELECT COUNT(DISTINCT e2.salary)
       FROM employee e2
       WHERE e2.departmentId = e.departmentId
         AND e2.salary > e.salary) < 3
ORDER BY d.name, e.salary DESC, e.name;


-- =====================================================================
-- 184. Department Highest Salary
-- =====================================================================
-- Same two tables. Return the employees with the highest salary in each
-- department, as Department, Employee, Salary. If two people tie for the
-- top, both are returned.

DELETE FROM employee;
INSERT INTO employee VALUES
    (1, 'Joe',   70000, 1),
    (2, 'Jim',   90000, 1),
    (3, 'Henry', 80000, 2),
    (4, 'Sam',   60000, 2),
    (5, 'Max',   90000, 1);        -- ties with Jim

-- Expected:
--   IT     Jim    90000
--   IT     Max    90000
--   Sales  Henry  80000

-- Version 1: DENSE_RANK per department, keep rank 1
-- This is the 185 query with the filter changed to rank = 1.
WITH ranked AS (
    SELECT departmentId, name, salary,
           DENSE_RANK() OVER (PARTITION BY departmentId
                              ORDER BY salary DESC) AS rnk
    FROM employee
)
SELECT d.name AS Department,
       r.name AS Employee,
       r.salary AS Salary
FROM ranked r
JOIN department d ON d.id = r.departmentId
WHERE r.rnk = 1
ORDER BY d.name, r.name;

-- Version 2: match each employee against the top salary of their department
-- Find the max salary per department first, then keep employees who have it.
SELECT d.name AS Department,
       e.name AS Employee,
       e.salary AS Salary
FROM employee e
JOIN department d ON d.id = e.departmentId
WHERE (e.departmentId, e.salary) IN (
    SELECT departmentId, MAX(salary)
    FROM employee
    GROUP BY departmentId
)
ORDER BY d.name, e.name;


-- =====================================================================
-- Notes for myself
-- =====================================================================
-- * Pick the ranking function by what ties should do. DENSE_RANK keeps the
--   ranks consecutive, so "Nth highest" means the Nth distinct value.
-- * 176 and 177 must return NULL, not an empty result, when the value does
--   not exist. Wrapping in MAX (or a scalar subquery) gives one NULL row.
-- * 184 and 185 are the same query with different filters (rank = 1 and
--   rank <= 3), so learn the pattern once.
-- * The window version ranks everything in one pass. The correlated
--   subquery versions are easier to explain but rescan the table per row.
