-- LeetCode 197: Rising Temperature (Easy)
-- Table: Weather(id, recordDate, temperature). recordDate is unique.
-- Goal: ids of the days whose temperature is higher than the day before (yesterday).
--
-- Two things to get right:
--   1. "Previous" means the previous CALENDAR day, not the previous row. If a date is
--      missing from the table, the row before it is not yesterday.
--   2. The previous-day value has to sit on the same row as today's value so a WHERE can compare them.

-- Sample data
CREATE TABLE Weather (id INT PRIMARY KEY, recordDate DATE, temperature INT);
INSERT INTO Weather VALUES
    (1, '2015-01-01', 10),
    (2, '2015-01-02', 25),
    (3, '2015-01-03', 20),
    (4, '2015-01-04', 30);

-- Version 1: self-join. Pair each day (today) with the row whose date is exactly one day earlier.
SELECT today.id
FROM Weather today
JOIN Weather yesterday
  ON today.recordDate = yesterday.recordDate + INTERVAL 1 DAY
WHERE today.temperature > yesterday.temperature;

-- Version 2: LAG window function. LAG looks one row back in date order.
-- The date check keeps it correct when days are missing.
WITH with_prev AS (
    SELECT id,
           recordDate,
           temperature,
           LAG(recordDate)   OVER (ORDER BY recordDate) AS prev_date,
           LAG(temperature)  OVER (ORDER BY recordDate) AS prev_temp
    FROM Weather
)
SELECT id
FROM with_prev
WHERE temperature > prev_temp
  AND recordDate = prev_date + INTERVAL 1 DAY;
