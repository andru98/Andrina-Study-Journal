-- =====================================================================
-- LeetCode 182: Duplicate Emails
-- =====================================================================
-- Problem: table Person(id, email). Report every email that appears
-- more than once. Return each duplicated email a single time, in any order.
-- Emails are lowercase and never NULL.
--
-- Dialect: standard SQL. Tested on DuckDB, written to run on PostgreSQL,
-- MySQL 8+, SQL Server and Snowflake too.
--
-- Pattern: "find values that repeat" = group by the value, keep groups
-- bigger than 1.
-- =====================================================================

CREATE TABLE person (id INT, email VARCHAR);

INSERT INTO person VALUES
    (1, 'a@b.com'),
    (2, 'c@d.com'),
    (3, 'a@b.com'),   -- a@b.com appears twice
    (4, 'x@y.com'),
    (5, 'x@y.com'),
    (6, 'x@y.com'),   -- x@y.com appears three times, must still be returned once
    (7, 'u@v.com'),   -- appears once, must NOT be returned
    (8, 'p@q.com'),
    (9, 'p@q.com');

-- Expected result for all versions below: a@b.com, p@q.com, x@y.com
-- (LeetCode's own example has only a@b.com twice, so it returns just a@b.com)


-- ---------------------------------------------------------------------
-- Version 1: my first solution (works, but wrapped for no reason)
-- ---------------------------------------------------------------------
SELECT email
FROM (
    SELECT email, COUNT(*) AS num_emails
    FROM person
    GROUP BY email
    HAVING COUNT(*) > 1
) AS dup;

-- Two things to tidy up here:
--   1. The outer SELECT adds nothing. The inner query already returns the
--      emails, and num_emails is computed but never used.
--   2. The alias on the subquery is required in MySQL and in older
--      PostgreSQL versions. Without it they raise an error.


-- ---------------------------------------------------------------------
-- Version 2: the standard answer (use this one)
-- ---------------------------------------------------------------------
SELECT email
FROM person
GROUP BY email
HAVING COUNT(*) > 1;

-- How it runs:
--   FROM person       read the rows
--   GROUP BY email    put identical emails in the same group
--   HAVING COUNT > 1  keep only groups with more than one row
--   SELECT email      one row per surviving group, so x@y.com (3 rows)
--                     comes out once
--
-- WHERE cannot do this job, because WHERE runs before grouping and
-- cannot see the group's count. HAVING runs after grouping.
--
-- Cost: one pass over the table, O(n). Nothing can beat that for this
-- problem, so the real "optimization" is removing the extra layer.


-- ---------------------------------------------------------------------
-- Version 3: self join (the slower way, shown for comparison)
-- ---------------------------------------------------------------------
SELECT DISTINCT p1.email
FROM person p1
JOIN person p2
  ON p1.email = p2.email
 AND p1.id < p2.id;

-- Pair each row with every LATER row that has the same email. If such a
-- pair exists, the email is duplicated. "p1.id < p2.id" removes
-- self-matches and mirror pairs.
-- DISTINCT is needed: x@y.com has three rows, so it forms three pairs.
-- Cost: O(n^2) in the worst case without an index. Fine as a talking
-- point, not as the answer.


-- ---------------------------------------------------------------------
-- Version 4: window function
-- ---------------------------------------------------------------------
SELECT DISTINCT email
FROM (
    SELECT email,
           COUNT(*) OVER (PARTITION BY email) AS cnt
    FROM person
) AS counted
WHERE cnt > 1;

-- Keeps every row and attaches the group size to it, then filters.
-- Useful when you also need the other columns (for example the ids of
-- the duplicate rows). For this problem it is more work than Version 2.


-- ---------------------------------------------------------------------
-- Version 5: EXISTS
-- ---------------------------------------------------------------------
SELECT DISTINCT email
FROM person p
WHERE EXISTS (
    SELECT 1
    FROM person q
    WHERE q.email = p.email
      AND q.id <> p.id
);

-- "Is there another row with the same email?" Same idea as the self join,
-- written as a question.


-- ---------------------------------------------------------------------
-- INTERVIEW TALKING POINTS
-- ---------------------------------------------------------------------
-- 1. Name the pattern first: "Find repeated values, so group and filter
--    on the count."
-- 2. Say why HAVING and not WHERE: the count only exists after grouping.
-- 3. Ask about NULLs. COUNT(*) counts rows, COUNT(email) skips NULLs, and
--    GROUP BY puts all NULLs in one group. This problem guarantees no NULLs.
-- 4. Ask about case and spaces. 'A@B.com' and 'a@b.com' are different
--    strings unless you apply LOWER(TRIM(email)).
-- 5. Follow-up: "return the full duplicate rows, not just the email".
--    Use Version 4 (window) or join Version 2 back to the table.
-- 6. Follow-up: "delete the duplicates but keep one row". Number the rows
--    per email with ROW_NUMBER() and delete the ones numbered above 1.
-- 7. At scale, an index on email lets the database read emails in order
--    and count them without building a hash table.
