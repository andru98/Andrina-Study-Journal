-- LeetCode 178: Rank Scores (Medium)
-- Table: Scores(id, score). Score has two decimal places.
-- Goal: rank scores from highest to lowest. Ties share a rank, and the next rank
--       after a tie is the next integer (no gaps). Return rows ordered by score desc.
--
-- No gaps after a tie is DENSE_RANK. RANK would give 1, 1, 3 and ROW_NUMBER 1, 2, 3.
-- In MySQL 8, rank is a reserved word (it is a window function name), so the output
-- column has to be written with backticks: `rank`.

-- Sample data
CREATE TABLE Scores (id INT PRIMARY KEY, score DECIMAL(4,2));
INSERT INTO Scores VALUES (1, 3.50), (2, 3.65), (3, 4.00), (4, 3.85), (5, 4.00), (6, 3.65);

-- Version 1: DENSE_RANK window function
SELECT score,
       DENSE_RANK() OVER (ORDER BY score DESC) AS `rank`
FROM Scores
ORDER BY score DESC;

-- Version 2: no window function. A score's rank is the number of DISTINCT scores
-- that are greater than or equal to it.
SELECT s.score,
       (SELECT COUNT(DISTINCT s2.score)
        FROM Scores s2
        WHERE s2.score >= s.score) AS `rank`
FROM Scores s
ORDER BY s.score DESC;
