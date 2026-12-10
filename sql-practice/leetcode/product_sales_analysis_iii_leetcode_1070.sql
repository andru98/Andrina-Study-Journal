-- LeetCode 1070: Product Sales Analysis III (Medium)
-- Table: Sales(sale_id, product_id, year, quantity, price). Primary key is (sale_id, year).
-- Goal: all sales rows from the FIRST year each product was sold.
--       Output: product_id, first_year, quantity, price.
--
-- Watch out: a product can have several sales in its first year, and ALL of them
-- must come back. So the filter has to keep ties.

-- Sample data. Product 100 has two sales in 2008, so the tie case is covered.
CREATE TABLE Sales (sale_id INT, product_id INT, year INT, quantity INT, price INT,
                    PRIMARY KEY (sale_id, year));
INSERT INTO Sales VALUES
    (1, 100, 2008, 10, 5),
    (2, 100, 2009, 12, 5),
    (3, 100, 2008, 3, 5),
    (7, 200, 2011, 15, 9);

-- Version 1: find each product's first year, then join back to get every sale in that year
WITH first_year_product AS (
    SELECT product_id, MIN(year) AS first_year
    FROM Sales
    GROUP BY product_id
)
SELECT f.product_id, f.first_year, s.quantity, s.price
FROM first_year_product f
INNER JOIN Sales s
        ON f.product_id = s.product_id
       AND f.first_year = s.year;

-- Version 2: window function. RANK (or DENSE_RANK) gives tied rows the same rank,
-- so every sale in the first year gets rank 1.
-- ROW_NUMBER would be wrong here, because it gives rank 1 to only one row per product.
SELECT product_id, year AS first_year, quantity, price
FROM (
    SELECT product_id, year, quantity, price,
           RANK() OVER (PARTITION BY product_id ORDER BY year) AS rnk
    FROM Sales
) ranked
WHERE rnk = 1;

-- Version 3: filter with a correlated subquery
SELECT s.product_id, s.year AS first_year, s.quantity, s.price
FROM Sales s
WHERE s.year = (SELECT MIN(year) FROM Sales WHERE product_id = s.product_id);
