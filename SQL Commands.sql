-- ============================================
-- Hybrid eCommerce Platform (SQL - MySQL Workbench)
-- Structured ACID Data: Users, Orders, Payments, Inventory
-- ============================================

SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE DATABASE IF NOT EXISTS ecommerce_hybrid
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ecommerce_hybrid;

-- ============================================
-- TABLES
-- ============================================

-- Users
CREATE TABLE users (
  user_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(100) NOT NULL,
  full_name VARCHAR(200) NOT NULL,
  phone VARCHAR(30),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Products
CREATE TABLE products (
  product_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  sku VARCHAR(50) NOT NULL UNIQUE,
  title VARCHAR(255) NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  stock_qty INT NOT NULL DEFAULT 0,
  status ENUM('ACTIVE','OUT_OF_STOCK','DISCONTINUED') NOT NULL DEFAULT 'ACTIVE',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Orders
CREATE TABLE orders (
  order_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  total_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  payment_status ENUM('UNPAID','PAID','FAILED','REFUNDED') DEFAULT 'UNPAID',
  order_status ENUM('PENDING','SHIPPED','DELIVERED','CANCELLED') DEFAULT 'PENDING',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- Order Items (1 Order = Many Products)
CREATE TABLE order_items (
  item_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  order_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  quantity INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Payments
CREATE TABLE payments (
  payment_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  order_id BIGINT UNSIGNED NOT NULL,
  provider ENUM('RAZORPAY','STRIPE','PAYPAL','COD') NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  status ENUM('SUCCESS','FAILED','PENDING') NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- Inventory Log (Auditing)
CREATE TABLE inventory_logs (
  log_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  product_id BIGINT UNSIGNED NOT NULL,
  change_qty INT NOT NULL,
  reason ENUM('ORDER','RESTOCK','ADJUST') NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- ============================================
-- SAMPLE DATA (100 Users, 50 Products, 120 Orders, etc.)
-- ============================================

DELIMITER $$

DROP PROCEDURE IF EXISTS seed_data $$
CREATE PROCEDURE seed_data()
BEGIN
  DECLARE i INT DEFAULT 1;

  -- Users: 100
  WHILE i <= 100 DO
    INSERT INTO users(email, password_hash, full_name, phone)
    VALUES (CONCAT('user',i,'@mail.com'), 'HASHEDPASSWORD', CONCAT('User ',i), CONCAT('900000',i));
    SET i = i + 1;
  END WHILE;

  -- Products: 50
  SET i = 1;
  WHILE i <= 50 DO
    INSERT INTO products(sku, title, price, stock_qty)
    VALUES (CONCAT('SKU',LPAD(i,4,'0')), CONCAT('Product ',i), 100+(i*5), 50);
    SET i = i + 1;
  END WHILE;

  -- Orders: 120
  SET i = 1;
  WHILE i <= 120 DO
    INSERT INTO orders(user_id, total_amount, payment_status, order_status)
    VALUES (1 + (i % 100), 0, 'PAID', 'DELIVERED');
    SET i = i + 1;
  END WHILE;

END $$

DELIMITER ;

CALL seed_data();


-- ============================================
-- Example Queries (Test after executing)
-- ============================================

-- 1) List all users (limit 10)
SELECT user_id, full_name, email, created_at
FROM users
ORDER BY user_id
LIMIT 10;

-- 2) List all products (limit 10)
SELECT product_id, sku, title, price, stock_qty
FROM products
ORDER BY product_id
LIMIT 10;

-- 3) Total Orders Count
SELECT COUNT(*) AS total_orders
FROM orders;

-- 4) Total Users Count
SELECT COUNT(*) AS total_users
FROM users;

-- 5) Top 5 Customers by Spending
SELECT u.user_id, u.full_name, SUM(o.total_amount) AS total_spent
FROM users u
JOIN orders o ON u.user_id = o.user_id
GROUP BY u.user_id
ORDER BY total_spent DESC
LIMIT 5;

-- 6) Customers with most number of orders
SELECT u.user_id, u.full_name, COUNT(o.order_id) AS order_count
FROM users u
JOIN orders o ON u.user_id = o.user_id
GROUP BY u.user_id
ORDER BY order_count DESC
LIMIT 5;

-- 7) Low Stock Products
SELECT sku, title, stock_qty
FROM products
WHERE stock_qty < 10
ORDER BY stock_qty ASC;

-- 8) View all orders with user name
SELECT o.order_id, u.full_name, o.total_amount, o.order_status, o.created_at
FROM orders o
JOIN users u ON o.user_id = u.user_id
ORDER BY o.order_id DESC
LIMIT 10;

-- 9) Check Order Items of an Order (Example: Order ID = 1)
SELECT oi.order_id, p.title, oi.quantity, oi.unit_price
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
WHERE oi.order_id = 1;

-- 10) Payment status summary
SELECT payment_status, COUNT(*) AS count
FROM orders
GROUP BY payment_status;

