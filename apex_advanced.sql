-- ============================================================
-- APEX ELECTRONICS — ADVANCED SQL: FUNCTIONS, VIEWS, PROCEDURES,
-- TRIGGERS, TRANSACTIONS, AND INDEXES
-- Platform: PostgreSQL 16
-- Run after setup.sql (schema + seed).
-- ============================================================


-- ############################################################
-- PART 1 — ADVANCED SQL FUNCTIONS
-- ############################################################

-- Query 1: Total sales per category (AGGREGATE function SUM).
-- Joins Orders -> Products -> Categories, then sums each order's amount
-- per category to show which categories drive the most revenue.
SELECT c.CategoryName,
       SUM(o.OrderAmount) AS TotalSales          -- aggregate
FROM   Orders     o
JOIN   Products   p ON o.ProductID  = p.ProductID
JOIN   Categories c ON p.CategoryID = c.CategoryID
GROUP  BY c.CategoryName
ORDER  BY TotalSales DESC;


-- Query 2: Format product + supplier contact info (STRING functions).
-- UPPER/INITCAP/LOWER normalize text, CONCAT builds a single contact
-- string, and LENGTH measures the product name.
SELECT UPPER(p.ProductName)                                AS product_upper,
       INITCAP(s.SupplierName)                             AS supplier_proper,
       CONCAT(s.Phone, '  |  ', LOWER(s.Email))            AS contact_info,
       LENGTH(p.ProductName)                               AS name_length
FROM   Products  p
JOIN   Suppliers s ON p.SupplierID = s.SupplierID
ORDER  BY p.ProductName;


-- Query 3: Orders summarized by purchase month, newest first (DATE/TIME
-- functions). EXTRACT pulls year/month; TO_CHAR gives the month name.
SELECT EXTRACT(YEAR  FROM o.OrderDate)::INT AS yr,
       EXTRACT(MONTH FROM o.OrderDate)::INT AS mo,
       TRIM(TO_CHAR(o.OrderDate, 'Month'))  AS month_name,
       COUNT(*)            AS order_count,
       SUM(o.OrderAmount)  AS monthly_sales
FROM   Orders o
GROUP  BY yr, mo, month_name
ORDER  BY yr DESC, mo DESC;          -- descending by purchase month


-- Query 4: 20% discount on the most expensive product (MATHEMATICAL +
-- CONVERSION functions). ROUND/multiplication compute the figures; the
-- subquery finds the max price; TO_CHAR and CAST convert numbers to a
-- formatted label and a typed value.
SELECT ProductName,
       UnitPrice,
       ROUND(UnitPrice * 0.80, 2)                                AS discounted_price,  -- math
       '$' || TO_CHAR(ROUND(UnitPrice * 0.80, 2), 'FM999990.00') AS discounted_label,  -- conversion (number -> text)
       CAST(UnitPrice * 0.20 AS NUMERIC(10,2))                   AS amount_saved        -- conversion (CAST)
FROM   Products
WHERE  UnitPrice = (SELECT MAX(UnitPrice) FROM Products);         -- most expensive


-- ############################################################
-- PART 2 — SCHEMA OBJECTS AND BUSINESS LOGIC
-- ############################################################

-- 2.1 VIEW: top 5 best-selling products by units sold.
-- A view stores the query so reports can simply "SELECT * FROM v_top5...".
CREATE OR REPLACE VIEW v_top5_bestsellers AS
SELECT p.ProductID,
       p.ProductName,
       SUM(o.Quantity)    AS units_sold,
       SUM(o.OrderAmount) AS revenue
FROM   Orders   o
JOIN   Products p ON o.ProductID = p.ProductID
GROUP  BY p.ProductID, p.ProductName
ORDER  BY units_sold DESC, revenue DESC
LIMIT  5;

-- Use the view:
SELECT * FROM v_top5_bestsellers;


-- 2.2 STORED PROCEDURE: given a product ID, return total quantity sold
-- and total revenue via OUT parameters.
CREATE OR REPLACE PROCEDURE get_product_sales(
    IN  p_product_id   INT,
    OUT total_quantity INT,
    OUT total_revenue  NUMERIC
)
LANGUAGE plpgsql AS $$
BEGIN
    SELECT COALESCE(SUM(o.Quantity), 0),
           COALESCE(SUM(o.OrderAmount), 0)
    INTO   total_quantity, total_revenue
    FROM   Orders o
    WHERE  o.ProductID = p_product_id;
END;
$$;

-- Execute the procedure for product 1 (OUT values come back as a row):
CALL get_product_sales(1, NULL, NULL);


-- 2.3 TRIGGER: log every QOH change into an audit table, plus a rule that
-- forbids negative stock.
CREATE TABLE IF NOT EXISTS Inventory_Audit (
    AuditID   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ProductID INT NOT NULL,
    OldQOH    INT,
    NewQOH    INT,
    ChangedAt TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Rule: prevent negative QOH (named CHECK constraint).
ALTER TABLE Products
    ADD CONSTRAINT chk_qoh_nonneg CHECK (QOH >= 0);

-- Trigger function: insert an audit row when QOH actually changes.
CREATE OR REPLACE FUNCTION log_qoh_change()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.QOH IS DISTINCT FROM OLD.QOH THEN
        INSERT INTO Inventory_Audit (ProductID, OldQOH, NewQOH)
        VALUES (OLD.ProductID, OLD.QOH, NEW.QOH);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_log_qoh ON Products;
CREATE TRIGGER trg_log_qoh
    AFTER UPDATE OF QOH ON Products
    FOR EACH ROW
    EXECUTE FUNCTION log_qoh_change();

-- Demonstrate the trigger (this UPDATE writes one audit row):
UPDATE Products SET QOH = QOH - 5 WHERE ProductID = 1;
SELECT * FROM Inventory_Audit;


-- 2.4 TRANSACTION: atomically reduce stock AND record the sale; if any
-- statement fails, the whole block rolls back (all-or-nothing).
-- Success path:
BEGIN;
    UPDATE Products SET QOH = QOH - 1 WHERE ProductID = 3;
    INSERT INTO Orders (CustomerID, ProductID, Quantity, OrderAmount, OrderDate, OrderTime)
    VALUES (1, 3, 1, 349.99, CURRENT_DATE, CURRENT_TIME);
COMMIT;

-- Failure path: the second statement violates the customer FK, so the
-- earlier stock decrement is rolled back too (nothing is left changed).
-- In psql an error aborts the transaction and COMMIT becomes ROLLBACK.
BEGIN;
    UPDATE Products SET QOH = QOH - 1 WHERE ProductID = 3;     -- valid
    INSERT INTO Orders (CustomerID, ProductID, Quantity, OrderAmount, OrderDate, OrderTime)
    VALUES (9999, 3, 1, 349.99, CURRENT_DATE, CURRENT_TIME);  -- CustomerID 9999 does not exist -> error
COMMIT;


-- 2.5 INDEX on a frequently queried column.
-- Orders.ProductID is used in almost every analytical query (the sales-by-
-- category join, the best-sellers view, and the get_product_sales
-- procedure all join/filter Orders on ProductID). As the Orders table
-- grows, this index lets PostgreSQL look up a product's orders directly
-- instead of scanning the whole table, speeding up those joins and lookups.
CREATE INDEX IF NOT EXISTS idx_orders_productid ON Orders (ProductID);

-- Show the planner can use it for a product lookup:
EXPLAIN SELECT * FROM Orders WHERE ProductID = 1;
