CREATE TABLE inventory (
    inventory_id  SERIAL        PRIMARY KEY,
    name          VARCHAR(100)  NOT NULL,
    size          VARCHAR(50)   NOT NULL,
    price         NUMERIC(5,2)  NOT NULL CHECK (price >= 0),
    quantity      INT           NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    last_updated  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- People and businesses that buy ice.
CREATE TABLE customers (
    customer_id  SERIAL        PRIMARY KEY,
    name         VARCHAR(100)  NOT NULL,
    address      VARCHAR(255)  NOT NULL,
    phone        VARCHAR(15)   NOT NULL
);

-- Order header.
-- customer_id may become NULL if the customer is deleted (ON DELETE SET NULL),
-- so the customer's name, phone and address are copied into the order
-- to keep the order readable.
CREATE TABLE orders (
    order_id          SERIAL        PRIMARY KEY,
    customer_id       INT           REFERENCES customers(customer_id) ON DELETE SET NULL,
    customer_name     VARCHAR(100)  NOT NULL DEFAULT '',
    customer_phone    VARCHAR(15)   NOT NULL DEFAULT '',
    customer_address  VARCHAR(255)  NOT NULL DEFAULT '',
    status            VARCHAR(20)   NOT NULL DEFAULT 'pending'
                      CHECK (status IN ('pending', 'confirmed', 'delivered', 'cancelled')),
    order_date        TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Order lines.
-- Deleting an order deletes its lines (CASCADE).
-- Deleting an inventory item keeps the line (SET NULL); the item's name,
-- size and price at the time of the order are copied into the line.
CREATE TABLE order_items (
    order_item_id  SERIAL        PRIMARY KEY,
    order_id       INT           NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    inventory_id   INT           REFERENCES inventory(inventory_id) ON DELETE SET NULL,
    quantity       INT           NOT NULL CHECK (quantity > 0),
    item_name      VARCHAR(100)  NOT NULL DEFAULT '',
    item_size      VARCHAR(50)   NOT NULL DEFAULT '',
    item_price     NUMERIC(5,2)  NOT NULL DEFAULT 0 CHECK (item_price >= 0)
);

-- Indexes on foreign keys that are joined often
CREATE INDEX idx_orders_customer         ON orders(customer_id);
CREATE INDEX idx_order_items_order       ON order_items(order_id);
CREATE INDEX idx_order_items_inventory   ON order_items(inventory_id);


INSERT INTO inventory (name, size, price, quantity) VALUES
('Tube Ice',    '25kg', 85.00,  500),   -- 1
('Block Ice',   '50kg', 160.00, 150),   -- 2
('Crushed Ice', '25kg', 95.00,  300),   -- 3
('Flake Ice',   '25kg', 110.00, 180),   -- 4
('Tube Ice',    '5kg',  25.00,  400),   -- 5
('Block Ice',   '25kg', 90.00,  120);   -- 6

INSERT INTO customers (name, address, phone) VALUES
('Mang Tonyo Fish Stall',      'Public Market, Roxas City',        '0917-000-0001'),  -- 1
('Baybay Seafood Grill',       'Baybay Beach Road, Roxas City',    '0917-000-0002'),  -- 2
('Sunset Cove Resort',         'Coastal Highway, Roxas City',      '0917-000-0003'),  -- 3
('Capiz Fresh Market Stall 12','Public Market, Roxas City',        '0917-000-0004'),  -- 4
('Lola Nena Carinderia',       'Rizal Street, Roxas City',         '0917-000-0005'),  -- 5
('Pueblo Ice Candy Shop',      'Arnaldo Boulevard, Roxas City',    '0917-000-0006'),  -- 6
('Dagat Fisherfolk Coop',      'Fishport, Roxas City',             '0917-000-0007'),  -- 7
('Maria Santos',               'Barangay Tiza, Roxas City',        '0917-000-0008'),  -- 8
('Tindahan ni Aling Rosa',     'Barangay Baybay, Roxas City',      '0917-000-0009');  -- 9 (no orders)

INSERT INTO orders (customer_id, status, order_date) VALUES
(1, 'delivered', '2026-11-25 08:30'),   -- order 1
(2, 'delivered', '2026-11-25 10:15'),   -- order 2
(3, 'delivered', '2026-11-26 09:00'),   -- order 3
(4, 'delivered', '2026-11-26 14:20'),   -- order 4
(5, 'confirmed', '2026-11-27 11:00'),   -- order 5
(6, 'pending',   '2026-11-28 08:45'),   -- order 6
(7, 'delivered', '2026-11-28 13:30'),   -- order 7
(1, 'confirmed', '2026-11-29 09:10'),   -- order 8
(2, 'pending',   '2026-11-29 15:40'),   -- order 9
(8, 'cancelled', '2026-11-30 10:05');   -- order 10

-- Copy each customer's name, phone and address into their orders
UPDATE orders o
SET customer_name    = c.name,
    customer_phone   = c.phone,
    customer_address = c.address
FROM customers c
WHERE c.customer_id = o.customer_id;

INSERT INTO order_items (order_id, inventory_id, quantity) VALUES
(1, 1, 40), (1, 2, 5),
(2, 3, 20), (2, 1, 10),
(3, 2, 30), (3, 4, 15),
(4, 1, 25),
(5, 3, 8),
(6, 1, 30), (6, 3, 10),
(7, 1, 60), (7, 2, 20),
(8, 5, 100),
(9, 4, 12), (9, 3, 15),
(10, 6, 4);

-- Copy each item's name, size and price into the order lines
UPDATE order_items oi
SET item_name  = i.name,
    item_size  = i.size,
    item_price = i.price
FROM inventory i
WHERE i.inventory_id = oi.inventory_id;

-- One row per order with its number of lines and total amount
CREATE VIEW v_order_totals AS
SELECT o.order_id,
       o.customer_name,
       o.status,
       o.order_date,
       COUNT(oi.order_item_id)                       AS item_count,
       COALESCE(SUM(oi.quantity * oi.item_price), 0) AS order_total
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.customer_name, o.status, o.order_date;

-- Q1. List all inventory
SELECT * FROM inventory ORDER BY inventory_id;

-- Q2. Low stock: items with fewer than 200 left
SELECT name, size, quantity
FROM inventory
WHERE quantity < 200
ORDER BY quantity;

-- Q3. Order details: each line with its subtotal
SELECT o.order_id,
       o.customer_name,
       oi.item_name,
       oi.item_size,
       oi.quantity,
       oi.item_price,
       oi.quantity * oi.item_price AS subtotal
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
ORDER BY o.order_id, oi.item_name;

-- Q4. Total amount of every order
SELECT * FROM v_order_totals ORDER BY order_id;

-- Q5. Sales per customer (cancelled orders ignored), highest first
SELECT c.name,
       COUNT(t.order_id)   AS orders_placed,
       SUM(t.order_total)  AS total_sales
FROM customers c
JOIN orders o         ON o.customer_id = c.customer_id
JOIN v_order_totals t ON t.order_id    = o.order_id
WHERE o.status <> 'cancelled'
GROUP BY c.name
ORDER BY total_sales DESC;

-- Q6. Best-selling items by units sold and revenue
SELECT oi.item_name,
       oi.item_size,
       SUM(oi.quantity)                 AS units_sold,
       SUM(oi.quantity * oi.item_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status <> 'cancelled'
GROUP BY oi.item_name, oi.item_size
ORDER BY units_sold DESC;

-- Q7. Number of orders per status
SELECT status, COUNT(*) AS total_orders
FROM orders
GROUP BY status
ORDER BY total_orders DESC;

-- Q8. Orders still to deliver (pending or confirmed), oldest first
SELECT o.order_id,
       o.customer_name,
       o.customer_address,
       o.status,
       t.order_total
FROM orders o
JOIN v_order_totals t ON t.order_id = o.order_id
WHERE o.status IN ('pending', 'confirmed')
ORDER BY o.order_date;

-- Q9. Customers who have never placed an order
SELECT c.customer_id, c.name
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- D1. INSERT: a new order for Sunset Cove Resort with two lines.
--     The customer and item details are copied with INSERT ... SELECT.
--     currval() reuses the order_id that was just generated.
INSERT INTO orders (customer_id, customer_name, customer_phone, customer_address)
SELECT customer_id, name, phone, address
FROM customers
WHERE customer_id = 3;

INSERT INTO order_items (order_id, inventory_id, quantity, item_name, item_size, item_price)
SELECT currval('orders_order_id_seq'), inventory_id, 20, name, size, price
FROM inventory WHERE inventory_id = 1;

INSERT INTO order_items (order_id, inventory_id, quantity, item_name, item_size, item_price)
SELECT currval('orders_order_id_seq'), inventory_id, 10, name, size, price
FROM inventory WHERE inventory_id = 3;

-- Take the sold ice out of stock
UPDATE inventory SET quantity = quantity - 20, last_updated = CURRENT_TIMESTAMP WHERE inventory_id = 1;
UPDATE inventory SET quantity = quantity - 10, last_updated = CURRENT_TIMESTAMP WHERE inventory_id = 3;

SELECT * FROM v_order_totals ORDER BY order_id DESC LIMIT 1;

-- D2. UPDATE: order 6 has been delivered
UPDATE orders SET status = 'delivered' WHERE order_id = 6;

SELECT order_id, customer_name, status FROM orders WHERE order_id = 6;

-- D3. UPDATE: raise the Tube Ice 25kg price.
--     Old orders keep their price because order_items stores item_price.
UPDATE inventory SET price = 90.00, last_updated = CURRENT_TIMESTAMP WHERE inventory_id = 1;

SELECT name, size, price FROM inventory WHERE inventory_id = 1;                 -- 90.00
SELECT order_id, item_name, item_price FROM order_items
WHERE order_id = 1 AND inventory_id = 1;                                        -- still 85.00

-- D4. DELETE a customer: ON DELETE SET NULL keeps their cancelled order,
--     with customer_id empty but customer_name still saved in the order.
DELETE FROM customers WHERE customer_id = 8;

SELECT order_id, customer_id, customer_name FROM orders WHERE order_id = 10;

-- D5. DELETE cancelled orders: ON DELETE CASCADE also removes their lines.
DELETE FROM orders WHERE status = 'cancelled';

SELECT * FROM orders WHERE order_id = 10;        -- no rows
SELECT * FROM order_items WHERE order_id = 10;   -- no rows
