-- LeetCode 1633: Percentage of Users Attended a Contest (Easy)
-- Tables: Users(user_id, user_name), Register(contest_id, user_id)
-- Goal: for each contest, the % of ALL users who registered, rounded to 2 decimals.
--       Sort by percentage desc, then contest_id asc.
--
-- Why Users is needed: Register only lists people who signed up for something.
-- The denominator is every user on the platform, so it has to come from Users.
-- (Dividing by a count taken from Register would make every contest look like 100%.)

-- Sample data so the file runs on its own
CREATE TABLE Users    (user_id INT PRIMARY KEY, user_name VARCHAR(20));
CREATE TABLE Register (contest_id INT, user_id INT, PRIMARY KEY (contest_id, user_id));

INSERT INTO Users VALUES (6, 'Alice'), (2, 'Bob'), (7, 'Alex');
INSERT INTO Register VALUES
    (215, 6), (209, 2), (208, 2), (210, 6), (208, 6), (209, 7),
    (209, 6), (215, 7), (208, 7), (210, 2), (207, 2), (210, 7);

-- Version 1: scalar subquery for the total (the one I submitted)
-- The subquery does not depend on the outer query, so it runs once.
SELECT contest_id,
       ROUND(COUNT(user_id) * 100.0 / (SELECT COUNT(*) FROM Users), 2) AS percentage
FROM Register
GROUP BY contest_id
ORDER BY percentage DESC, contest_id ASC;

-- Version 2: compute the total once in a CTE and CROSS JOIN it in.
-- Same result. It reads top to bottom, and the total can be reused.
WITH total AS (
    SELECT COUNT(*) AS n FROM Users
)
SELECT r.contest_id,
       ROUND(COUNT(r.user_id) * 100.0 / t.n, 2) AS percentage
FROM Register r
CROSS JOIN total t
GROUP BY r.contest_id, t.n
ORDER BY percentage DESC, r.contest_id ASC;
