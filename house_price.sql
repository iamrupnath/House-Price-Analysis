-- Active: 1755704517343@@127.0.0.1@3306@house_prices
use house_prices;

CREATE TABLE properties (
    area_type VARCHAR(100),
    availability VARCHAR(100),
    location VARCHAR(255),
    size VARCHAR(50),
    society VARCHAR(100),
    total_sqft VARCHAR(50),
    bath INT,
    balcony INT,
    price DECIMAL(15, 2)
);

select * from properties limit 50;

-- update the table itself and replace blank/NULL values with "Not Provided"
UPDATE properties set society = 'Not Provided' WHERE society = '';

-----------------------------------------------------------------------------------------------------------

-- Problem Set

-- Q1: Find the top 10 most expensive locations in terms of average price per square foot.

SELECT location, Round(AVG(price / total_sqft), 2) as avg_price_per_sqft
FROM properties
GROUP BY
    location
ORDER BY avg_price_per_sqft DESC
LIMIT 10;

-- Q2: Identify all locations where the average number of bathrooms is greater than the average number of bedrooms.

SELECT
    location,
    AVG(bath) as avg_bathrooms,
    AVG(
        CAST(
            SUBSTRING_INDEX(size, ' ', 1) AS UNSIGNED
        )
    ) as avg_bedrooms
FROM properties
GROUP BY
    location
HAVING
    avg_bathrooms > avg_bedrooms;

-- Q3: List the top 5 societies with the highest average house price (only consider societies with at least 10 properties).

SELECT society, ROUND(AVG(price), 2) AS Avg_house_price
from properties
WHERE
    society != 'Not Provided'
GROUP BY
    society
HAVING
    COUNT(*) >= 10
ORDER BY Avg_house_price DESC
LIMIT 5;

-- Q4: Find the availability status with the maximum number of properties and calculate the average price for that status.

WITH
    MaxAvailability AS (
        SELECT
            availability,
            COUNT(*) AS property_count,
            ROUND(AVG(price), 2) AS avg_price
        FROM properties
        GROUP BY
            availability
        ORDER BY property_count DESC
        LIMIT 5
    )
SELECT
    availability,
    property_count,
    avg_price
FROM MaxAvailability;

-- Q5: Compare 2 BHK and 3 BHK houses: Find locations where the average price of a 2 BHK is higher than the average price of a 3 BHK.
SELECT a.location, ROUND(a.Agv_Price, 2) AS 2BHK, ROUND(b.Agv_Price, 2) AS 3BHK
FROM (
        SELECT location, AVG(price) AS Agv_Price
        FROM properties
        WHERE
            size = '2 BHK'
        GROUP BY
            location
    ) a
    JOIN (
        SELECT location, AVG(price) AS Agv_Price
        FROM properties
        WHERE
            size = '3 BHK'
        GROUP BY
            location
    ) b ON a.location = b.location
WHERE
    a.Agv_Price > b.Agv_Price;

-- Q6: Find the top 5 locations with the largest average total_sqft but restrict results to houses with price less than 100 lakhs.

SELECT location, ROUND(AVG(total_sqft), 2) AS avg_total_sqft
FROM properties
WHERE
    price * total_sqft < 10000000
GROUP BY
    location
ORDER BY avg_total_sqft DESC
LIMIT 5;

-- CTE

with
    largest_sqft AS (
        SELECT location, ROUND(AVG(total_sqft), 2) AS avg_total_sqft
        FROM properties
        WHERE
            price * total_sqft < 10000000
        GROUP BY
            location
    )
SELECT location, avg_total_sqft
FROM largest_sqft
ORDER BY avg_total_sqft DESC
LIMIT 5;

-- Q7: Find properties where the number of bathrooms is greater than the number of bedrooms (hint: extract bedrooms from the 'size' column).

SELECT
    location,
    size,
    bath,
    price,
    total_sqft
FROM properties
WHERE
    bath > CAST(
        SUBSTRING_INDEX(size, ' ', 1) AS UNSIGNED
    );

-- Q8: Identify locations where more than 50% of houses do not have a balcony.

SELECT
    location,
    COUNT(
        CASE
            WHEN balcony = 0
            OR balcony IS NULL THEN 1
        END
    ) AS no_balcony,
    COUNT(*) AS total_houses,
    ROUND(
        COUNT(
            CASE
                WHEN balcony = 0
                OR balcony IS NULL THEN 1
            END
        ) * 100.0 / COUNT(*), 2
    ) AS percent_no_balcony
FROM properties
GROUP BY
    location
HAVING
    percent_no_balcony > 50;

-- Q9: Find the correlation-like trend: Do larger total_sqft values always mean higher prices?
-- Write a query that groups sqft into ranges (e.g., 0–1000, 1001–2000, etc.) and calculates the average price for each range.

WITH
    sqft_ranges AS (
        SELECT
            CASE
                WHEN CAST(total_sqft AS UNSIGNED) BETWEEN 0 AND 1000  THEN '0-1000'
                WHEN CAST(total_sqft AS UNSIGNED) BETWEEN 1001 AND 2000  THEN '1001-2000'
                WHEN CAST(total_sqft AS UNSIGNED) BETWEEN 2001 AND 3000  THEN '2001-3000'
                WHEN CAST(total_sqft AS UNSIGNED) BETWEEN 3001 AND 4000  THEN '3001-4000'
                ELSE '4000+'
            END AS sqft_range,
            price
        FROM properties
        WHERE
            total_sqft REGEXP '^[0-9]+$'
    )
SELECT sqft_range, ROUND(AVG(price), 2) AS avg_price
FROM sqft_ranges
GROUP BY
    sqft_range
ORDER BY MIN(
        CAST(
            SUBSTRING_INDEX(sqft_range, '-', 1) AS UNSIGNED
        )
    );

-- Q10: Find all locations where the price per square foot is significantly above the city-wide average (say, more than 1.5 times).

WITH
    city_avg AS (
        SELECT AVG(
                price / CAST(total_sqft AS UNSIGNED)
            ) AS avg_price_per_sqft
        FROM properties
        WHERE
            total_sqft REGEXP '^[0-9]+$'
    ),
    location_avg AS (
        SELECT location, AVG(
                price / CAST(total_sqft AS UNSIGNED)
            ) AS avg_price_per_sqft
        FROM properties
        WHERE
            total_sqft REGEXP '^[0-9]+$'
        GROUP BY
            location
    )
SELECT l.location, ROUND(l.avg_price_per_sqft, 2) AS location_avg_sqft_price
FROM location_avg l
    JOIN city_avg c
WHERE
    l.avg_price_per_sqft > 1.5 * c.avg_price_per_sqft
ORDER BY location_avg_sqft_price DESC;