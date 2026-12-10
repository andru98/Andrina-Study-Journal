-- LeetCode 196: Delete Duplicate Emails (Easy)
-- Table: Person(id, email). id is the primary key.
-- Goal: DELETE duplicate emails, keeping only the row with the smallest id for each email.
--
-- Idea: for each email, the row we keep is the first one by id. Every other row
-- with that email is a duplicate and must go.
--
-- Each version below starts from the same data, so they can be run one at a time.

-- Sample data (run this before each version to reset the table)
CREATE TABLE Person (id INT PRIMARY KEY, email VARCHAR(50));
INSERT INTO Person VALUES (1, 'john@example.com'), (2, 'bob@example.com'), (3, 'john@example.com');

-- Version 1: keep the MIN(id) per email, delete everything else
DELETE FROM Person
WHERE id NOT IN (
    SELECT MIN(id)
    FROM Person
    GROUP BY email
);

-- Version 2: ROW_NUMBER. Number the rows inside each email by id. Row 1 is the keeper,
-- every row numbered 2 or higher is a duplicate.
-- The window function has to live in a subquery, because DELETE's WHERE cannot use it directly.
DELETE FROM Person
WHERE id IN (
    SELECT id
    FROM (
        SELECT id,
               ROW_NUMBER() OVER (PARTITION BY email ORDER BY id) AS rn
        FROM Person
    ) numbered
    WHERE rn > 1
);

-- Version 3: self-join. Delete a row when the same email exists with a smaller id.
-- (PostgreSQL syntax. MySQL writes it as: DELETE p1 FROM Person p1 JOIN Person p2 ON ...)
DELETE FROM Person p1
USING Person p2
WHERE p1.email = p2.email
  AND p1.id > p2.id;
