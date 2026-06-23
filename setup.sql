-- Schema + seed for the Apex Electronics database (PostgreSQL port of the
-- earlier SQLite schema). Used so the advanced-feature script is runnable
-- end-to-end.

DROP TABLE IF EXISTS Inventory_Audit CASCADE;
DROP TABLE IF EXISTS Orders     CASCADE;
DROP TABLE IF EXISTS Products   CASCADE;
DROP TABLE IF EXISTS Customers  CASCADE;
DROP TABLE IF EXISTS Suppliers  CASCADE;
DROP TABLE IF EXISTS Categories CASCADE;

CREATE TABLE Categories (
    CategoryID   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    CategoryName VARCHAR(100) NOT NULL UNIQUE
);
CREATE TABLE Suppliers (
    SupplierID   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    SupplierName VARCHAR(150) NOT NULL,
    Phone        VARCHAR(20),
    Email        VARCHAR(100) UNIQUE
);
CREATE TABLE Customers (
    CustomerID   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    CustomerName VARCHAR(150) NOT NULL,
    Phone        VARCHAR(20),
    Email        VARCHAR(100) UNIQUE,
    Address      VARCHAR(255)
);
CREATE TABLE Products (
    ProductID   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ProductName VARCHAR(200)  NOT NULL,
    CategoryID  INT NOT NULL REFERENCES Categories(CategoryID),
    SupplierID  INT NOT NULL REFERENCES Suppliers(SupplierID),
    UnitPrice   NUMERIC(10,2) NOT NULL CHECK (UnitPrice >= 0),
    QOH         INT NOT NULL DEFAULT 0   -- non-negative rule added in Part 2.3

);
CREATE TABLE Orders (
    OrderID     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    CustomerID  INT NOT NULL REFERENCES Customers(CustomerID),
    ProductID   INT NOT NULL REFERENCES Products(ProductID),
    Quantity    INT NOT NULL CHECK (Quantity > 0),
    OrderAmount NUMERIC(10,2) NOT NULL CHECK (OrderAmount >= 0),
    OrderDate   DATE NOT NULL,
    OrderTime   TIME NOT NULL
);

INSERT INTO Categories (CategoryName) VALUES
    ('Laptops & Computers'), ('Smartphones'), ('Audio & Headphones'),
    ('Televisions & Displays'), ('Accessories'), ('Tablets');

INSERT INTO Suppliers (SupplierName, Phone, Email) VALUES
    ('TechSource Inc.',         '(555) 100-1001', 'info@techsource.com'),
    ('Global Electronics Ltd.', '(555) 100-1002', 'orders@globalelec.com'),
    ('ProTech Supplies',        '(555) 100-1003', 'supply@protech.com'),
    ('ElectroParts Co.',        '(555) 100-1004', 'sales@electroparts.com'),
    ('DigiWorld Distributors',  '(555) 100-1005', 'contact@digiworld.com');

INSERT INTO Customers (CustomerName, Phone, Email, Address) VALUES
    ('John Smith',     '(555) 200-1001', 'john.smith@email.com', '123 Main St, Boston, MA'),
    ('Sarah Johnson',  '(555) 200-1002', 'sarah.j@email.com',    '456 Oak Ave, Chicago, IL'),
    ('Michael Brown',  '(555) 200-1003', 'm.brown@email.com',    '789 Pine Rd, Houston, TX'),
    ('Emily Davis',    '(555) 200-1004', 'emily.d@email.com',    '321 Elm St, Phoenix, AZ'),
    ('Robert Wilson',  '(555) 200-1005', 'r.wilson@email.com',   '654 Maple Dr, Seattle, WA');

INSERT INTO Products (ProductName, CategoryID, SupplierID, UnitPrice, QOH) VALUES
    ('Dell XPS 15 Laptop',         1, 1, 1299.99,  45),
    ('Samsung Galaxy S24 Ultra',   2, 2, 1199.99, 120),
    ('Sony WH-1000XM5 Headphones', 3, 3,  349.99,  88),
    ('LG C3 55" OLED TV',          4, 1, 1499.99,  22),
    ('Anker USB-C 7-in-1 Hub',     5, 4,   49.99, 250),
    ('Apple iPad Pro 12.9"',       6, 5, 1099.99,  67),
    ('Apple MacBook Air M3',       1, 1, 1099.99,  55);

-- Orders span several months so the date-function report has variety.
INSERT INTO Orders (CustomerID, ProductID, Quantity, OrderAmount, OrderDate, OrderTime) VALUES
    (1, 1, 1, 1299.99, '2024-01-15', '10:30:00'),
    (2, 2, 2, 2399.98, '2024-01-16', '14:15:00'),
    (3, 3, 1,  349.99, '2024-02-17', '09:45:00'),
    (4, 5, 3,  149.97, '2024-02-18', '16:00:00'),
    (5, 4, 1, 1499.99, '2024-03-19', '11:30:00'),
    (1, 2, 1, 1199.99, '2024-03-20', '13:00:00'),
    (2, 1, 1, 1299.99, '2024-03-21', '15:45:00'),
    (3, 6, 2, 2199.98, '2024-04-02', '12:10:00');
