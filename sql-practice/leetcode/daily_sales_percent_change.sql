-- =====================================================================
-- Daily sales: percent change against the previous day
-- =====================================================================
-- Question: for each day, how much did sales move compared with the day before,
--           as a percentage of the day before?
--
--     pct_change = (today - yesterday) / yesterday * 100
--
-- Things that make this trickier than it looks:
--   1. The table can hold many sales per day, so aggregate to one row per day first.
--   2. The first day has no previous day, so its result is NULL.
--   3. If yesterday's sales were 0, the percentage is undefined. NULLIF turns the
--      zero into NULL so the division returns NULL instead of an error.
--   4. LAG looks at the previous ROW, not the previous DATE. When a day is missing
--      from the table the three versions below answer different questions, so I
--      wrote all three and left a gap in the sample data on purpose.
-- =====================================================================

CREATE TABLE sales (sale_id INT PRIMARY KEY, sale_date DATE, amount DECIMAL(10,2));

INSERT INTO sales VALUES
    (1, '2026-12-01',  60),
    (2, '2026-12-01',  40),     -- Dec 1 total: 100
    (3, '2026-12-02', 150),
    (4, '2026-12-03',  75),
    (5, '2026-12-04',   0),     -- a day with zero sales
    (6, '2026-12-05',  30),
    (7, '2026-12-07',  90);     -- Dec 6 is missing on purpose


-- ---------------------------------------------------------------------
-- Version 1: LAG (compare with the previous row that exists)
-- Simplest option. Dec 7 is compared with Dec 5 because Dec 6 has no row.
-- ---------------------------------------------------------------------
WITH daily AS (
    SELECT sale_date, SUM(amount) AS sales
    FROM sales
    GROUP BY sale_date
),
with_prev AS (
    SELECT sale_date,
           sales,
           LAG(sales) OVER (ORDER BY sale_date) AS prev_sales
    FROM daily
)
SELECT sale_date,
       sales,
       prev_sales,
       ROUND((sales - prev_sales) * 100.0 / NULLIF(prev_sales, 0), 2) AS pct_change
FROM with_prev
ORDER BY sale_date;
-- Expected: NULL, 50.0, -50.0, -100.0, NULL (yesterday was 0), then Dec 7 = 200.0 (vs Dec 5)


-- ---------------------------------------------------------------------
-- Version 2: self-join on the date (compare with the previous CALENDAR day)
-- If yesterday has no row, the result is NULL instead of comparing across the gap.
-- ---------------------------------------------------------------------
WITH daily AS (
    SELECT sale_date, SUM(amount) AS sales
    FROM sales
    GROUP BY sale_date
)
SELECT d.sale_date,
       d.sales,
       p.sales AS prev_sales,
       ROUND((d.sales - p.sales) * 100.0 / NULLIF(p.sales, 0), 2) AS pct_change
FROM daily d
LEFT JOIN daily p
       ON p.sale_date = d.sale_date - INTERVAL 1 DAY
ORDER BY d.sale_date;
-- Expected: same as version 1 for Dec 1 to Dec 5, but Dec 7 is NULL (Dec 6 does not exist)


-- ---------------------------------------------------------------------
-- Version 3: calendar table (a missing day counts as 0 sales)
-- Build every date between the first and last sale, fill empty days with 0, then use LAG.
-- ---------------------------------------------------------------------
WITH RECURSIVE calendar AS (
    SELECT MIN(sale_date) AS dt FROM sales
    UNION ALL
    SELECT CAST(dt + INTERVAL 1 DAY AS DATE)
    FROM calendar
    WHERE dt < (SELECT MAX(sale_date) FROM sales)
),
daily AS (
    SELECT sale_date, SUM(amount) AS sales
    FROM sales
    GROUP BY sale_date
),
filled AS (
    SELECT c.dt AS sale_date,
           COALESCE(d.sales, 0) AS sales
    FROM calendar c
    LEFT JOIN daily d ON d.sale_date = c.dt
),
with_prev AS (
    SELECT sale_date,
           sales,
           LAG(sales) OVER (ORDER BY sale_date) AS prev_sales
    FROM filled
)
SELECT sale_date,
       sales,
       prev_sales,
       ROUND((sales - prev_sales) * 100.0 / NULLIF(prev_sales, 0), 2) AS pct_change
FROM with_prev
ORDER BY sale_date;
-- Expected: same through Dec 5, then Dec 6 = -100.0 (0 sales), Dec 7 = NULL (yesterday was 0)
