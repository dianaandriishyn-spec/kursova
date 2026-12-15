SET NAMES utf8mb4;
USE new_shop;

DROP FUNCTION IF EXISTS fn_money;
DROP FUNCTION IF EXISTS fn_password_hash;
DROP PROCEDURE IF EXISTS sp_checkout;
DROP PROCEDURE IF EXISTS sp_register_return;
DROP PROCEDURE IF EXISTS sp_create_account;
DROP PROCEDURE IF EXISTS sp_login;
DROP TRIGGER IF EXISTS trg_receipt_items_bi;
DROP TRIGGER IF EXISTS trg_receipt_items_ai;
DROP TRIGGER IF EXISTS trg_return_items_bi;
DROP TRIGGER IF EXISTS trg_return_items_ai;
DROP TRIGGER IF EXISTS trg_purchases_bu;
DROP TRIGGER IF EXISTS trg_purchases_au;

DELIMITER //

CREATE FUNCTION fn_money(p_value DECIMAL(14,2))
RETURNS VARCHAR(30)
DETERMINISTIC NO SQL
BEGIN
    RETURN CONCAT(REPLACE(REPLACE(FORMAT(p_value, 2), ',', ' '), '.', ','), ' грн');
END //

CREATE FUNCTION fn_password_hash(p_salt CHAR(16), p_password VARCHAR(100))
RETURNS CHAR(64)
DETERMINISTIC NO SQL
BEGIN
    RETURN SHA2(CONCAT(p_salt, p_password), 256);
END //

CREATE TRIGGER trg_receipt_items_bi
BEFORE INSERT ON receipt_items
FOR EACH ROW
BEGIN
    DECLARE v_qty INT;
    DECLARE v_active BOOLEAN;
    SELECT quantity, is_active INTO v_qty, v_active
    FROM products WHERE product_id = NEW.product_id;
    IF v_active = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Товар знято з продажу';
    END IF;
    IF v_qty < NEW.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостатньо товару на складі';
    END IF;
END //

CREATE TRIGGER trg_receipt_items_ai
AFTER INSERT ON receipt_items
FOR EACH ROW
BEGIN
    UPDATE products SET quantity = quantity - NEW.quantity
    WHERE product_id = NEW.product_id;
END //

-- Повернення
CREATE TRIGGER trg_return_items_bi
BEFORE INSERT ON return_items
FOR EACH ROW
BEGIN
    DECLARE v_left INT;
    SELECT quantity - returned_qty INTO v_left
    FROM receipt_items WHERE receipt_item_id = NEW.receipt_item_id;
    IF NEW.quantity > v_left THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Кількість повернення перевищує непогашену кількість у чеку';
    END IF;
END //

-- Повернення
CREATE TRIGGER trg_return_items_ai
AFTER INSERT ON return_items
FOR EACH ROW
BEGIN
    UPDATE receipt_items SET returned_qty = returned_qty + NEW.quantity
    WHERE receipt_item_id = NEW.receipt_item_id;
    UPDATE products p
    JOIN receipt_items i ON i.product_id = p.product_id
    SET p.quantity = p.quantity + NEW.quantity
    WHERE i.receipt_item_id = NEW.receipt_item_id;
END //

-- Закупівля
CREATE TRIGGER trg_purchases_bu
BEFORE UPDATE ON purchases
FOR EACH ROW
BEGIN
    IF OLD.status = 'Отримано' AND NEW.status <> 'Отримано' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Отриману закупівлю змінити не можна';
    END IF;
    IF NEW.status = 'Отримано' AND OLD.status <> 'Отримано' THEN
        SET NEW.received_at = NOW();
    END IF;
END //

-- Закупівля
CREATE TRIGGER trg_purchases_au
AFTER UPDATE ON purchases
FOR EACH ROW
BEGIN
    IF NEW.status = 'Отримано' AND OLD.status <> 'Отримано' THEN
        UPDATE products p
        JOIN purchase_items pi ON pi.product_id = p.product_id
        SET p.quantity   = p.quantity + pi.quantity,
            p.cost_price = pi.cost_price
        WHERE pi.purchase_id = NEW.purchase_id;
    END IF;
END //

-- Оформлення продажу з кошика конкретного касира
CREATE PROCEDURE sp_checkout(
    IN  p_cashier_id   INT,
    IN  p_payment      VARCHAR(10),
    IN  p_has_card     BOOLEAN,
    OUT p_receipt_id   INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_pid, v_qty, v_promo INT;
    DECLARE v_price, v_pct DECIMAL(10,2);
    DECLARE cur CURSOR FOR
        SELECT c.product_id, c.quantity FROM cart_items c
        WHERE c.cashier_id = p_cashier_id ORDER BY c.cart_item_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_receipt_id = NULL;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM cart_items WHERE cashier_id = p_cashier_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Кошик касира порожній';
    END IF;

    START TRANSACTION;
    INSERT INTO receipts (sale_date, cashier_id, payment_method, has_discount_card)
    VALUES (NOW(), p_cashier_id, p_payment, p_has_card);
    SET p_receipt_id = LAST_INSERT_ID();

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_pid, v_qty;
        IF v_done = 1 THEN LEAVE read_loop; END IF;
        
        SELECT price INTO v_price FROM products WHERE product_id = v_pid FOR UPDATE;
        SET v_promo = NULL, v_pct = 0;
        SELECT promotion_id, promo_pct INTO v_promo, v_pct
        FROM v_product_catalog WHERE product_id = v_pid;
        SET v_pct = LEAST(90, COALESCE(v_pct, 0) + IF(p_has_card, 5, 0));
        INSERT INTO receipt_items (receipt_id, product_id, quantity, unit_price, discount_pct, promotion_id)
        VALUES (p_receipt_id, v_pid, v_qty, v_price, v_pct, v_promo);
    END LOOP;
    CLOSE cur;

    DELETE FROM cart_items WHERE cashier_id = p_cashier_id;   -- лише кошик цього касира
    COMMIT;
END //

-- Повернення
CREATE PROCEDURE sp_register_return(
    IN  p_receipt_id     INT,
    IN  p_items          JSON,
    IN  p_last_name      VARCHAR(50),
    IN  p_first_name     VARCHAR(50),
    IN  p_middle_name    VARCHAR(50),
    IN  p_phone          CHAR(13),
    IN  p_reason         VARCHAR(200),
    IN  p_card_last4     CHAR(4),
    IN  p_processed_by   INT,
    OUT p_return_id      INT)
BEGIN
    DECLARE v_method VARCHAR(10);
    DECLARE v_sale DATETIME;
    DECLARE v_amount DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_return_id = NULL;
        RESIGNAL;
    END;

    SELECT payment_method, sale_date INTO v_method, v_sale
    FROM receipts WHERE receipt_id = p_receipt_id;
    IF v_sale IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Чек не знайдено';
    END IF;
    IF DATEDIFF(NOW(), v_sale) > 14 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Минуло більше 14 днів з дня покупки';
    END IF;

    START TRANSACTION;
    SELECT ROUND(SUM(i.line_total * j.qty / i.quantity), 2) INTO v_amount
    FROM JSON_TABLE(p_items, '$[*]' COLUMNS (
            item_id INT PATH '$.receipt_item_id',
            qty     INT PATH '$.quantity')) j
    JOIN receipt_items i ON i.receipt_item_id = j.item_id AND i.receipt_id = p_receipt_id;
    IF v_amount IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Позиції не належать цьому чеку';
    END IF;

    INSERT INTO product_returns (receipt_id, customer_last_name, customer_first_name,
        customer_middle_name, customer_phone, reason, refund_method, card_last4,
        refund_amount, processed_by)
    VALUES (p_receipt_id, p_last_name, p_first_name, p_middle_name, p_phone, p_reason,
        v_method, IF(v_method = 'Картка', p_card_last4, NULL), v_amount, p_processed_by);
    SET p_return_id = LAST_INSERT_ID();

    INSERT INTO return_items (return_id, receipt_item_id, quantity)
    SELECT p_return_id, j.item_id, j.qty
    FROM JSON_TABLE(p_items, '$[*]' COLUMNS (
            item_id INT PATH '$.receipt_item_id',
            qty     INT PATH '$.quantity')) j;    

    UPDATE receipts r
    SET r.status = IF((SELECT SUM(quantity - returned_qty) FROM receipt_items
                       WHERE receipt_id = p_receipt_id) = 0, 'Повернено', 'Частково повернено')
    WHERE r.receipt_id = p_receipt_id;
    COMMIT;
END //

-- Створення облікового запису 
CREATE PROCEDURE sp_create_account(
    IN p_worker_id INT,
    IN p_login     VARCHAR(50),
    IN p_password  VARCHAR(100))
BEGIN
    DECLARE v_salt CHAR(16);
    IF CHAR_LENGTH(p_password) < 8 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Пароль має містити щонайменше 8 символів';
    END IF;
    SET v_salt = LEFT(SHA2(RANDOM_BYTES(16), 256), 16);
    INSERT INTO accounts (worker_id, login, password_salt, password_hash)
    VALUES (p_worker_id, p_login, v_salt, fn_password_hash(v_salt, p_password));
END //

-- Вхід 
CREATE PROCEDURE sp_login(IN p_login VARCHAR(50), IN p_password VARCHAR(100))
BEGIN
    SELECT a.worker_id, v.full_name, v.role_name
    FROM accounts a
    JOIN v_worker_card v ON v.worker_id = a.worker_id
    WHERE a.login = p_login
      AND a.is_active = TRUE
      AND a.password_hash = fn_password_hash(a.password_salt, p_password);
    UPDATE accounts SET last_login_at = NOW()
    WHERE login = p_login AND is_active = TRUE
      AND password_hash = fn_password_hash(password_salt, p_password);
END //

DELIMITER ;

-- Індекс для найважчого запиту 
ANALYZE TABLE receipts, receipt_items, products, brands;
EXPLAIN
SELECT b.brand_name, SUM(i.line_total) AS revenue
FROM receipts r
JOIN receipt_items i ON i.receipt_id = r.receipt_id
JOIN products p ON p.product_id = i.product_id
JOIN brands b ON b.brand_id = p.brand_id
WHERE r.sale_date >= '2026-11-01' AND r.sale_date < '2026-12-01'
GROUP BY b.brand_name;

CREATE INDEX idx_receipts_sale_date ON receipts (sale_date);
EXPLAIN
SELECT b.brand_name, SUM(i.line_total) AS revenue
FROM receipts r
JOIN receipt_items i ON i.receipt_id = r.receipt_id
JOIN products p ON p.product_id = i.product_id
JOIN brands b ON b.brand_id = p.brand_id
WHERE r.sale_date >= '2026-11-01' AND r.sale_date < '2026-12-01'
GROUP BY b.brand_name;


DROP USER IF EXISTS 'fc_owner'@'localhost', 'fc_admin'@'localhost', 'fc_deputy'@'localhost',
                    'fc_cashier'@'localhost', 'fc_storekeeper'@'localhost';
DROP ROLE IF EXISTS 'app_owner', 'app_admin', 'app_deputy', 'app_cashier', 'app_storekeeper';
CREATE ROLE 'app_owner', 'app_admin', 'app_deputy', 'app_cashier', 'app_storekeeper';

-- Власник
GRANT SELECT, INSERT, UPDATE, DELETE ON new_shop.* TO 'app_owner';
GRANT EXECUTE ON new_shop.* TO 'app_owner';

-- Адміністратор
GRANT SELECT ON new_shop.v_worker_card TO 'app_admin';
GRANT SELECT (worker_id, last_name, first_name, middle_name, position_id, phone, email,hire_date, dismissal_date) ON new_shop.workers TO 'app_admin';
GRANT SELECT ON new_shop.positions TO 'app_admin';
GRANT SELECT ON new_shop.work_shifts  TO 'app_admin';
GRANT INSERT, UPDATE, DELETE ON new_shop.work_shifts TO 'app_admin';
GRANT SELECT ON new_shop.store_hours  TO 'app_admin';
GRANT SELECT ON new_shop.v_product_catalog TO 'app_admin';
GRANT SELECT ON new_shop.v_receipt_totals TO 'app_admin';
GRANT SELECT ON new_shop.v_sales_lines  TO 'app_admin';
GRANT SELECT ON new_shop.v_purchase_summary TO 'app_admin';
GRANT SELECT ON new_shop.suppliers TO 'app_admin';
GRANT SELECT ON new_shop.brands TO 'app_admin';
GRANT SELECT ON new_shop.promotions TO 'app_admin';
GRANT SELECT ON new_shop.product_returns TO 'app_admin';
GRANT SELECT ON new_shop.return_items TO 'app_admin';
GRANT SELECT, INSERT, UPDATE ON new_shop.purchases  TO 'app_admin';
GRANT SELECT, INSERT, UPDATE ON new_shop.purchase_items TO 'app_admin';
GRANT EXECUTE ON PROCEDURE new_shop.sp_register_return TO 'app_admin';

-- Заступник
GRANT SELECT ON new_shop.v_worker_card TO 'app_deputy';
GRANT SELECT ON new_shop.work_shifts TO 'app_deputy';
GRANT SELECT ON new_shop.v_product_catalog TO 'app_deputy';
GRANT SELECT ON new_shop.v_receipt_totals TO 'app_deputy';
GRANT SELECT ON new_shop.v_sales_lines TO 'app_deputy';
GRANT SELECT ON new_shop.v_purchase_summary TO 'app_deputy';
GRANT SELECT (supplier_id, company_name, country, phone, email) ON new_shop.suppliers TO 'app_deputy';
GRANT EXECUTE ON PROCEDURE new_shop.sp_register_return  TO 'app_deputy';

-- Касир
GRANT SELECT ON new_shop.v_product_catalog TO 'app_cashier';
GRANT SELECT, INSERT, UPDATE, DELETE ON new_shop.cart_items TO 'app_cashier';
GRANT SELECT ON new_shop.v_receipt_totals TO 'app_cashier';
GRANT SELECT ON new_shop.v_sales_lines TO 'app_cashier';
GRANT EXECUTE ON PROCEDURE new_shop.sp_checkout TO 'app_cashier';
GRANT EXECUTE ON PROCEDURE new_shop.sp_register_return TO 'app_cashier';

-- Працівник складу
GRANT SELECT, INSERT ON new_shop.products TO 'app_storekeeper';
GRANT SELECT ON new_shop.brands TO 'app_storekeeper';
GRANT SELECT ON new_shop.v_product_catalog TO 'app_storekeeper';
GRANT SELECT ON new_shop.v_purchase_summary TO 'app_storekeeper';
GRANT SELECT ON new_shop.purchases  TO 'app_storekeeper';
GRANT SELECT ON new_shop.purchase_items TO 'app_storekeeper';
GRANT UPDATE (status) ON new_shop.purchases TO 'app_storekeeper';

CREATE USER 'fc_owner'@'localhost' IDENTIFIED BY 'Owner#2026' DEFAULT ROLE 'app_owner';
CREATE USER 'fc_admin'@'localhost' IDENTIFIED BY 'Admin#2026' DEFAULT ROLE 'app_admin';
CREATE USER 'fc_deputy'@'localhost' IDENTIFIED BY 'Deputy#2026' DEFAULT ROLE 'app_deputy';
CREATE USER 'fc_cashier'@'localhost' IDENTIFIED BY 'Cashier#2026' DEFAULT ROLE 'app_cashier';
CREATE USER 'fc_storekeeper'@'localhost' IDENTIFIED BY 'Storekeeper#2026' DEFAULT ROLE 'app_storekeeper';

SHOW GRANTS FOR 'fc_cashier'@'localhost' USING 'app_cashier';