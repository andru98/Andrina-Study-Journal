-- =====================================================================
-- FIRST_VALUE, LAST_VALUE and the frame trap
-- =====================================================================
-- Exercise 1: first and last salary per department, ordered by hire date.
-- Exercise 2: latest status per order from an event log.
--
-- The trap. LAST_VALUE with only an ORDER BY does NOT return the last row of the
-- partition. When a window has an ORDER BY, the default frame is
--     RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
-- meaning "from the start of the partition up to the current row". The last row of
-- that frame is the current row itself, so LAST_VALUE just returns this row's own value.
-- The fix is to widen the frame to the whole partition:
--     ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
-- FIRST_VALUE does not hit this, because the frame always starts at the beginning.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Exercise 1: first and last salary per department
-- ---------------------------------------------------------------------
CREATE TABLE employees (
    emp_id     INT PRIMARY KEY,
    name       VARCHAR(30),
    department VARCHAR(20),
    hire_date  DATE,
    salary     INT
);

INSERT INTO employees VALUES
    (1, 'Ava',  'Engineering', '2019-03-01',  90000),
    (2, 'Ben',  'Engineering', '2020-06-15', 105000),
    (3, 'Cara', 'Engineering', '2022-01-10',  98000),
    (4, 'Dan',  'Sales',       '2018-09-01',  70000),
    (5, 'Eli',  'Sales',       '2021-04-01',  65000),
    (6, 'Fay',  'HR',          '2020-02-01',  60000);

-- 1a. The trap, on purpose: no frame, so last_salary just repeats each row's own salary.
SELECT name, department, hire_date, salary,
       FIRST_VALUE(salary) OVER (PARTITION BY department ORDER BY hire_date) AS first_salary,
       LAST_VALUE(salary)  OVER (PARTITION BY department ORDER BY hire_date) AS last_salary_wrong
FROM employees
ORDER BY department, hire_date;

-- 1b. Correct: widen the frame to the whole department.
-- Written one row per employee. DISTINCT then collapses it to one row per department.
SELECT DISTINCT
       department,
       FIRST_VALUE(salary) OVER w AS first_salary,
       LAST_VALUE(salary)  OVER w AS last_salary
FROM employees
WINDOW w AS (PARTITION BY department
             ORDER BY hire_date
             ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)
ORDER BY department;

-- 1c. Same result without LAST_VALUE: reverse the sort and use FIRST_VALUE.
-- Handy because FIRST_VALUE never needs a frame.
SELECT DISTINCT
       department,
       FIRST_VALUE(salary) OVER (PARTITION BY department ORDER BY hire_date ASC)  AS first_salary,
       FIRST_VALUE(salary) OVER (PARTITION BY department ORDER BY hire_date DESC) AS last_salary
FROM employees
ORDER BY department;


-- ---------------------------------------------------------------------
-- Exercise 2: latest status per order from an event log
-- ---------------------------------------------------------------------
CREATE TABLE order_events (
    event_id   INT PRIMARY KEY,
    order_id   INT,
    status     VARCHAR(20),
    event_time TIMESTAMP
);

INSERT INTO order_events VALUES
    (1, 101, 'placed',    '2026-12-01 09:00:00'),
    (2, 101, 'paid',      '2026-12-01 09:30:00'),
    (3, 101, 'shipped',   '2026-12-02 10:00:00'),
    (4, 102, 'placed',    '2026-12-01 11:00:00'),
    (5, 102, 'cancelled', '2026-12-01 11:20:00'),
    (6, 103, 'placed',    '2026-12-03 08:00:00');

-- 2a. ROW_NUMBER, newest event first, keep row 1. This is the one I would reach for.
-- event_id is a tie-breaker so two events with the same timestamp still give one winner.
SELECT order_id, status, event_time
FROM (
    SELECT order_id, status, event_time,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY event_time DESC, event_id DESC) AS rn
    FROM order_events
) latest
WHERE rn = 1
ORDER BY order_id;

-- 2b. LAST_VALUE with the full frame, then DISTINCT. Works, but it needs the frame
-- (see the trap above) and does not handle ties explicitly.
SELECT DISTINCT
       order_id,
       LAST_VALUE(status) OVER (PARTITION BY order_id
                                ORDER BY event_time, event_id
                                ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS latest_status
FROM order_events
ORDER BY order_id;

-- 2c. No window function: join each order to its newest timestamp.
SELECT e.order_id, e.status, e.event_time
FROM order_events e
JOIN (SELECT order_id, MAX(event_time) AS max_time
      FROM order_events
      GROUP BY order_id) m
  ON m.order_id = e.order_id AND m.max_time = e.event_time
ORDER BY e.order_id;
-- If two events share the newest timestamp, this version returns both rows.
