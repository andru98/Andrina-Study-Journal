-- =====================================================================
-- LeetCode 180: Consecutive Numbers
-- =====================================================================
-- Problem: table Logs(id, num). id is unique and goes up by 1 on every
-- row. Return every number that appears at least three times in a row,
-- each number once, in any order.
--
-- Dialect: standard SQL window functions. Tested on DuckDB, and written to
-- run on PostgreSQL, MySQL 8+, SQL Server and Snowflake.
--
-- Pattern: runs of equal values in sequence = "gaps and islands".
-- =====================================================================

CREATE TABLE logs (id INT, num INT);

INSERT INTO logs VALUES
    (1, 1), (2, 1), (3, 1),          -- 1 three times in a row
    (4, 2),
    (5, 1),                          -- 1 again, but the run was broken
    (6, 2), (7, 2),                  -- 2 appears three times overall, never in a row
    (8, 3), (9, 3), (10, 3), (11, 3),-- 3 four times in a row, must be returned once
    (12, 5), (13, 5);                -- 5 only twice

-- Expected result for every version below: 1 and 3


-- ---------------------------------------------------------------------
-- Version 1: LEAD twice (my solution, accepted)
-- ---------------------------------------------------------------------
SELECT DISTINCT num AS ConsecutiveNums
FROM (
    SELECT num,
           LEAD(num, 1) OVER (ORDER BY id) AS next1,
           LEAD(num, 2) OVER (ORDER BY id) AS next2
    FROM logs
) AS t
WHERE num = next1
  AND num = next2;

-- Each row looks at the next two rows. If all three values match, this row
-- starts a run of three. DISTINCT collapses a long run (like the four 3s,
-- which start two runs of three) and repeated runs into one answer.
-- Cost: one pass in id order, O(n). On a real table the primary key
-- already gives the order, so no extra sort is needed.


-- ---------------------------------------------------------------------
-- Version 2: same logic, named window
-- ---------------------------------------------------------------------
SELECT DISTINCT num AS ConsecutiveNums
FROM (
    SELECT num,
           LEAD(num, 1) OVER w AS next1,
           LEAD(num, 2) OVER w AS next2
    FROM logs
    WINDOW w AS (ORDER BY id)
) AS t
WHERE num = next1
  AND num = next2;

-- Identical result and speed. The window is defined once, so the two
-- functions visibly share it. Nothing is faster, it just reads better.


-- ---------------------------------------------------------------------
-- Version 3: LEAD that also checks the ids
-- ---------------------------------------------------------------------
SELECT DISTINCT num AS ConsecutiveNums
FROM (
    SELECT num,
           id,
           LEAD(num, 1) OVER (ORDER BY id) AS next1,
           LEAD(num, 2) OVER (ORDER BY id) AS next2,
           LEAD(id, 2)  OVER (ORDER BY id) AS id2
    FROM logs
) AS t
WHERE num = next1
  AND num = next2
  AND id2 = id + 2;

-- Version 1 assumes the ids have no holes, which this problem guarantees.
-- LEAD moves by ROW, not by id value. If a row were missing, for example
-- ids 1, 2, 4 all holding the same number, Version 1 would call that
-- "three in a row". The extra id2 = id + 2 test rejects it.
-- On this problem's data Versions 1 and 3 always agree.


-- ---------------------------------------------------------------------
-- Version 4: self join on the primary key
-- ---------------------------------------------------------------------
SELECT DISTINCT l1.num AS ConsecutiveNums
FROM logs l1
JOIN logs l2 ON l2.id = l1.id + 1 AND l2.num = l1.num
JOIN logs l3 ON l3.id = l1.id + 2 AND l3.num = l1.num;

-- No window functions. Each row looks up the next two ids directly.
-- It checks the ids, so it is safe with holes. With the primary key
-- index, each lookup is quick, but it is harder to extend to "N in a row".


-- ---------------------------------------------------------------------
-- Version 5: gaps and islands (best when the run length changes)
-- ---------------------------------------------------------------------
SELECT DISTINCT num AS ConsecutiveNums
FROM (
    SELECT num,
           ROW_NUMBER() OVER (ORDER BY id)
         - ROW_NUMBER() OVER (PARTITION BY num ORDER BY id) AS island
    FROM logs
) AS t
GROUP BY num, island
HAVING COUNT(*) >= 3;

-- Rows in the same unbroken run of one number share the same island
-- value. "At least 5 in a row" only changes 3 to 5 in HAVING. Versions 1 to
-- 4 would need two more LEAD columns or two more joins.
-- Like Version 1, this counts rows and not id values, so it also assumes
-- the ids have no holes. I tested ids 1, 2, 4 all holding the same number:
-- Versions 1, 2 and 5 report it, Versions 3 and 4 correctly do not.


-- ---------------------------------------------------------------------
-- INTERVIEW TALKING POINTS
-- ---------------------------------------------------------------------
-- 1. Say the pattern: "consecutive equal values, so gaps and islands, or
--    LEAD for a fixed length of three."
-- 2. For exactly 3 in a row, LEAD is the shortest and clearest. State
--    that it relies on ids with no holes, and how you would guard it.
-- 3. For "N in a row" where N may change, use the island version.
-- 4. DISTINCT is required. A run of four produces two matching rows, and
--    a number can have several separate runs.
-- 5. The LEAD and island versions each read the table once in id order.
--    Do not claim the self join is faster or slower without testing it.
