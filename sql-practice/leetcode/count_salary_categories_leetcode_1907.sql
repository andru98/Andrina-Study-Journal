-- LeetCode 1907: Count Salary Categories (Medium)
-- Table: Accounts(account_id, income)
-- Goal: number of accounts in each of three salary categories, always returning
--       all three rows (0 when a category has no accounts).
--   Low Salary      : income < 20000
--   Average Salary  : 20000 <= income <= 50000
--   High Salary     : income > 50000
--
-- The trap: if you only GROUP BY the category of the real rows, a category with
-- no accounts simply disappears. So I build a fixed list of the three category
-- names and LEFT JOIN the counts onto it.

-- Sample data so the file runs on its own
CREATE TABLE Accounts (account_id INT PRIMARY KEY, income INT);
INSERT INTO Accounts VALUES (3, 108939), (2, 12747), (8, 87709), (6, 91796);

-- Version 1: fixed category list + LEFT JOIN (the approach I started with)
WITH labeled AS (
    SELECT account_id,
           CASE WHEN income < 20000 THEN 'Low Salary'
                WHEN income <= 50000 THEN 'Average Salary'
                ELSE 'High Salary'
           END AS category
    FROM Accounts
),
categories AS (
    SELECT 'Low Salary' AS category
    UNION ALL SELECT 'Average Salary'
    UNION ALL SELECT 'High Salary'
)
SELECT c.category,
       COUNT(l.account_id) AS accounts_count   -- COUNT(column) ignores NULLs, so no match gives 0
FROM categories c
LEFT JOIN labeled l ON l.category = c.category
GROUP BY c.category;

-- Version 2: count each bucket separately and stack the three results
SELECT 'Low Salary' AS category,
       COUNT(*) AS accounts_count
FROM Accounts WHERE income < 20000
UNION ALL
SELECT 'Average Salary', COUNT(*)
FROM Accounts WHERE income BETWEEN 20000 AND 50000
UNION ALL
SELECT 'High Salary', COUNT(*)
FROM Accounts WHERE income > 50000;
