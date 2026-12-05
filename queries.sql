-- =====================================================================
-- WellCareCorp Enterprise Database: Analytical Queries (Oracle)
-- MIS 531 Enterprise Data Management, University of Arizona (Fall 2026)
--
-- 10 business queries using joins, subqueries (including correlated
-- subqueries), CTEs (WITH), GROUP BY / HAVING, and CASE aggregation.
-- Run after schema.sql and loading data.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Query 1: Teams Serving More Clients Than the Average Team
-- This query identifies teams that serve more clients than the average
-- team. The main query joins the TEAM, CLIENT, and EMPLOYEES tables to
-- count the number of clients assigned to each team and show the team
-- lead's name. The HAVING clause uses a subquery to calculate the average
-- number of clients per team and returns only the teams above that
-- average.
-- ---------------------------------------------------------------------
SELECT t.teamID,
       t.teamName,
       e.firstName || ' ' || e.lastName AS teamLead,
       COUNT(c.clientID) AS clientCount
FROM TEAM t
JOIN CLIENT c
    ON t.teamID = c.teamID
JOIN EMPLOYEES e
    ON t.teamLead = e.employeeID
GROUP BY t.teamID, t.teamName, e.firstName, e.lastName
HAVING COUNT(c.clientID) > (
    SELECT AVG(teamClientCount)
    FROM (
        SELECT COUNT(*) AS teamClientCount
        FROM CLIENT
        GROUP BY teamID
    )
)
ORDER BY clientCount DESC;


-- ---------------------------------------------------------------------
-- Query 2: Duplicate Client Records
-- This query identifies duplicate client records in the database. The
-- subquery groups clients by organization name, street, and zip code and
-- uses HAVING to find any combination that appears more than once. The
-- main query returns every client record matching those duplicates and
-- joins the TEAM table to show which team each record is assigned to.
-- ---------------------------------------------------------------------
SELECT c.clientID,
       c.organizationName,
       c.primaryStreet,
       c.primaryCity,
       c.primaryState,
       c.primaryContactName,
       t.teamName
FROM CLIENT c
JOIN TEAM t
    ON c.teamID = t.teamID
WHERE (c.organizationName, c.primaryStreet, c.primaryZip) IN (
    SELECT organizationName, primaryStreet, primaryZip
    FROM CLIENT
    GROUP BY organizationName, primaryStreet, primaryZip
    HAVING COUNT(*) > 1
)
ORDER BY c.organizationName, c.clientID;


-- ---------------------------------------------------------------------
-- Query 3: Above Average Employee Salaries
-- The purpose of this query is to show how managers can see which
-- salary workers are receiving a higher-than-average salary at the company,
-- and to see it in an ordered list in descending order (highest value
-- first). By having in the WHERE clause a subquery that analyzes salary
-- workers and calculates the average payrate. Then, that average payrate
-- becomes the comparison for other payrates, resulting in names that have
-- a salary above that payrate.
-- ---------------------------------------------------------------------
SELECT
    employeeID AS "Employee ID",
    firstName AS "First Name",
    lastName AS "Last Name",
    payRate AS "Pay Rate"
FROM employees
WHERE wageType = 'salary'
  AND payRate > (
      SELECT AVG(payrate)
      FROM employees
      WHERE wageType = 'salary'
  )
ORDER BY payrate DESC;


-- ---------------------------------------------------------------------
-- Query 4: Employee Training Due
-- The purpose of the following query is to join the tables EMPLOYEES and
-- COURSE_COMPLETION so that managers would be able to know what employees,
-- that have taken training in the past, are now overdue for the C101
-- Course. After joining the tables, we use WHERE to get the employeeID that
-- has taken the course C101. From there, we use HAVING clause to filter
-- the completion dates to show those that haven't done it in more than a
-- year on the date you are checking it (SYSDATE).
-- ---------------------------------------------------------------------
SELECT e.employeeid AS "Employee ID",
e.firstName AS "First Name",
e.lastName AS "Last Name",
MAX(cc.completionDate) AS "Last Training Completed"
FROM
    EMPLOYEES e
JOIN
    COURSE_COMPLETION cc ON e.employeeID = cc.employeeID
WHERE
    e.employeeID IN (
        SELECT employeeID
        FROM COURSE_COMPLETION
        WHERE courseNumber = 'C101'
    )
GROUP BY e.employeeID,
e.firstName,
e.lastName
HAVING
    MAX(cc.completionDate) < SYSDATE - 365;


-- ---------------------------------------------------------------------
-- Query 5: Highest Cost Product in Each Product Line
-- This query identifies the highest-cost product in each product line. The
-- WITH clause first calculates the maximum average unit cost for each
-- line. The main query joins PRODUCT to that result on both line number
-- and cost, so only the top product in each line is returned. It then
-- joins PRODUCT_LINE, PRODUCT_GROUP and BRAND to show the line, group and
-- brand names. The case notes that the top item in each product line is of
-- special interest, so this report supports product line managers.
-- ---------------------------------------------------------------------
WITH LINE_MAX AS (
    SELECT LINENO,
           MAX(AVGUNITCOST) AS MAX_COST
    FROM   PRODUCT
    GROUP BY LINENO
)
SELECT pg.GROUPNAME    AS "Product Group",
       pl.LINENAME     AS "Product Line",
       p.PRODUCTID     AS "Product ID",
       p.PRODUCTNAME AS "Highest-Cost Product",
       b.BRANDNAME     AS "Brand",
       p.AVGUNITCOST AS "Avg Unit Cost"
FROM   PRODUCT p
JOIN   LINE_MAX lm
       ON p.LINENO = lm.LINENO
       AND p.AVGUNITCOST = lm.MAX_COST
JOIN   PRODUCT_LINE pl
       ON p.LINENO = pl.LINENO
JOIN   PRODUCT_GROUP pg
       ON pl.GROUPID = pg.GROUPID
JOIN   BRAND b
       ON p.BRANDID = b.BRANDID
ORDER BY pg.GROUPNAME, pl.LINENAME;


-- ---------------------------------------------------------------------
-- Query 6: Brands Sold Across More Than One Product Line
-- This query identifies brands whose products are sold in more than one
-- product line. It joins BRAND, PRODUCT and PRODUCT_LINE, groups the
-- results by brand, and counts the distinct product lines, distinct
-- product groups and total products for each brand, along with the average
-- unit cost. The HAVING clause keeps only brands that appear in more than
-- one product line. This report helps brand managers see which brands span
-- multiple lines and groups.
-- ---------------------------------------------------------------------
SELECT b.BRANDID                    AS "Brand ID",
       b.BRANDNAME                  AS "Brand",
       COUNT(DISTINCT p.LINENO)     AS "Product Lines",
       COUNT(DISTINCT pl.GROUPID)   AS "Product Groups",
       COUNT(p.PRODUCTID)           AS "Products",
       ROUND(AVG(p.AVGUNITCOST), 2) AS "Avg Unit Cost"
FROM   BRAND b
JOIN   PRODUCT p
       ON b.BRANDID = p.BRANDID
JOIN   PRODUCT_LINE pl
       ON p.LINENO = pl.LINENO
GROUP BY b.BRANDID, b.BRANDNAME
HAVING COUNT(DISTINCT p.LINENO) > 1
ORDER BY "Product Lines" DESC, b.BRANDNAME;


-- ---------------------------------------------------------------------
-- Query 7: Order Fulfillment and Rush Order Activity by Team
-- This query provides a summary of order activity by client service team.
-- It combines data from the TEAM and ORDERS tables and aggregates the
-- results at the team level. For each team, the query reports the total
-- number of orders processed, the number of rush orders, the number of
-- fulfilled orders, and the average discount applied to orders. The HAVING
-- clause filters the results to include only teams that have processed at
-- least three orders, while the final output is sorted in descending order
-- based on total order volume.
-- ---------------------------------------------------------------------
SELECT
    t.teamID,
    t.teamName,
    COUNT(o.orderID) AS totalOrders,
    SUM(CASE
               WHEN o.isRushOrder = 'Y' THEN 1
               ELSE 0
         END) AS rushOrders,
    SUM(CASE
               WHEN o.status = 'Fulfilled' THEN 1
               ELSE 0
         END) AS fulfilledOrders,
    ROUND(AVG(NVL(o.orderDiscount, 0)), 2) AS avgOrderDiscount
FROM TEAM t
JOIN ORDERS o
    ON t.teamID = o.teamID
GROUP BY
    t.teamID,
    t.teamName
HAVING COUNT(o.orderID) >= 3
ORDER BY
    totalOrders DESC;


-- ---------------------------------------------------------------------
-- Query 8: Fulfilled Orders Shipped Faster Than Their Team’s Average
-- This query identifies fulfilled orders that were shipped more quickly
-- than the average fulfilled order processed by the same team. It combines
-- data from the ORDERS, CLIENT, and TEAM tables to display details about
-- each order, the client organization, and the team responsible for
-- handling it. A correlated subquery calculates the average time between
-- the order date and shipping date for fulfilled orders within each team.
-- The main query then selects only those orders whose shipping time falls
-- below their team's average, highlighting orders that were completed more
-- efficiently than typical for that team.
-- ---------------------------------------------------------------------
SELECT
    o.orderID,
    c.organizationName,
    t.teamName,
    o.orderDate,
    o.shippingDate,
    (o.shippingDate - o.orderDate) AS daysToShip
FROM ORDERS o
JOIN CLIENT c
    ON o.clientID = c.clientID
JOIN TEAM t
    ON o.teamID = t.teamID
WHERE o.status = 'Fulfilled'
AND o.shippingDate IS NOT NULL
AND (o.shippingDate - o.orderDate) < (
    SELECT AVG(o2.shippingDate - o2.orderDate)
    FROM ORDERS o2
    WHERE o2.teamID = o.teamID
    AND o2.status = 'Fulfilled'
    AND o2.shippingDate IS NOT NULL
)
ORDER BY
    t.teamName,
    daysToShip;


-- ---------------------------------------------------------------------
-- Query 9: Clients with Above-Average Feedback Volume
-- This query identifies clients that submitted more feedback than the
-- average client. The WITH clause first calculates the number of feedback
-- records for each client. The main query joins those totals to the CLIENT
-- table and compares each client’s feedback count to the average feedback
-- count across all clients.
-- ---------------------------------------------------------------------
WITH CLIENT_FEEDBACK_TOTALS AS (
    SELECT
        CLIENTID,
        COUNT(*) AS FEEDBACK_COUNT
    FROM FEEDBACK
    GROUP BY CLIENTID
)
SELECT
    c.CLIENTID AS "Client ID",
    c.ORGANIZATIONNAME AS "Client Organization",
    cft.FEEDBACK_COUNT AS "Total Feedback Submitted"
FROM CLIENT c
JOIN CLIENT_FEEDBACK_TOTALS cft
    ON c.CLIENTID = cft.CLIENTID
WHERE cft.FEEDBACK_COUNT > (
    SELECT AVG(FEEDBACK_COUNT)
    FROM CLIENT_FEEDBACK_TOTALS
)
ORDER BY cft.FEEDBACK_COUNT DESC;


-- ---------------------------------------------------------------------
-- Query 10: Feedback Sentiment by Product Line Manager
-- This query summarizes the positive, neutral, and negative feedback
-- handled by each Product Line Manager. It joins the FEEDBACK,
-- PRODUCT_LINE_MANAGER, and EMPLOYEES tables, groups the results by
-- manager, and uses CASE statements to count each type of feedback. The
-- HAVING clause limits the results to managers who have handled at least
-- five feedback records.
-- ---------------------------------------------------------------------
SELECT
    e.EMPLOYEEID AS "PL Manager ID",
    e.FIRSTNAME || ' ' || e.LASTNAME AS "PL Manager Name",
    SUM(CASE
        WHEN f.FEEDBACKTEXT LIKE 'Positive:%' THEN 1
        ELSE 0
    END) AS "Positive Feedback",
    SUM(CASE
        WHEN f.FEEDBACKTEXT LIKE 'Neutral:%' THEN 1
        ELSE 0
    END) AS "Neutral Feedback",
    SUM(CASE
        WHEN f.FEEDBACKTEXT LIKE 'Negative:%' THEN 1
        ELSE 0
    END) AS "Negative Feedback",
    COUNT(f.FEEDBACKID) AS "Total Feedback Handled"
FROM FEEDBACK f
JOIN PRODUCT_LINE_MANAGER plm
    ON f.EMPLOYEEID = plm.EMPLOYEEID
JOIN EMPLOYEES e
    ON plm.EMPLOYEEID = e.EMPLOYEEID
GROUP BY
    e.EMPLOYEEID,
    e.FIRSTNAME,
    e.LASTNAME
HAVING COUNT(f.FEEDBACKID) >= 5
ORDER BY "Total Feedback Handled" DESC;
