USE new_shop;

DROP FUNCTION IF EXISTS fn_money;
CREATE FUNCTION fn_money(p_amount DECIMAL(12,2))
RETURNS VARCHAR(30)
DETERMINISTIC NO SQL
RETURN CONCAT(REPLACE(FORMAT(COALESCE(p_amount, 0), 2, 'de_DE'), '.', ' '), ' грн');

CREATE OR REPLACE VIEW v_receipt_totals AS
SELECT r.receipt_number AS receipt_id,
       r.sale_date AS sold_at,
       r.worker_id,
       CONCAT(w.worker_last_name, ' ', w.worker_first_name) AS cashier_name,
       r.payment_method,
       r.discount_card AS has_discount_card,
       it.items_qty,
       it.gross_total,
       it.total,
       COALESCE(rt.returned_total, 0) AS returned_total,
       it.total - COALESCE(rt.returned_total, 0) AS net_total,
       CASE WHEN rt.returned_total IS NULL THEN it.cost_total ELSE 0 END AS net_cost,
       r.status_product AS status
FROM Cash_register_receipt AS r
JOIN Workers AS w ON w.worker_id = r.worker_id
JOIN (SELECT h.receipt_number_id,
             SUM(h.amount_id) AS items_qty,
             SUM(h.amount_id * h.price_id) AS gross_total,
             ROUND(SUM(h.amount_id * h.new_price_id), 2) AS total,
             SUM(h.amount_id * s.cost_price) AS cost_total
      FROM History_receipts AS h
      JOIN Shop_storage AS s ON s.product_id = h.product_id
      GROUP BY h.receipt_number_id) AS it ON it.receipt_number_id = r.receipt_number
LEFT JOIN (SELECT pr.receipt_number_id, SUM(pr.cost) AS returned_total
           FROM Product_return AS pr
           GROUP BY pr.receipt_number_id) AS rt ON rt.receipt_number_id = r.receipt_number;

CREATE OR REPLACE VIEW v_product_catalog AS
SELECT ss.product_id,
       ss.barcode,
       ss.category,
       ss.brand_name,
       sp.country AS brand_country,
       ss.human,
       ss.color,
       ss.size,
       ss.amount,
       ss.price,
       pm.best_promo AS promotion_name,
       ROUND(GREATEST(0, LEAST(
           COALESCE(ss.price * (100 - pm.pct) / 100, ss.price),
           COALESCE(ss.price - pm.fixed, ss.price))), 2) AS promo_price,
       ss.status,
       CASE WHEN COALESCE(ss.amount, 0) = 0 OR ss.status = 'Продано' THEN 'Немає в наявності'
            WHEN ss.amount <= 3 THEN 'Закінчується'
            ELSE 'В наявності' END AS stock_state
FROM Shop_storage AS ss
LEFT JOIN Suppliers AS sp ON sp.brand_name = ss.brand_name
LEFT JOIN LATERAL (
       SELECT MAX(CASE WHEN p.discount_type = 'Відсоток' THEN p.discount_value END) AS pct,
              MAX(CASE WHEN p.discount_type = 'Фіксована сума' THEN p.discount_value END) AS fixed,
              MAX(p.promotion_name)                                                       AS best_promo
       FROM Promotions AS p
       WHERE (p.category_id = ss.category OR p.supplier_id = sp.number)
         AND CURDATE() BETWEEN p.start_date AND p.end_date) AS pm ON TRUE;

CREATE OR REPLACE VIEW v_worker_card AS
SELECT w.worker_id,
       CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS full_name,
       p.position_name,
       r.role_name,
       a.login,
       a.is_active,
       w.worker_phone,
       w.worker_gmail,
       w.worker_start_work,
       w.worker_finish_work,
       CASE WHEN w.worker_finish_work IS NULL THEN 'Працює' ELSE 'Звільнений' END AS work_status,
       (SELECT COUNT(*) FROM Work_shifts AS ws WHERE ws.worker_id = w.worker_id) AS shifts_total
FROM Workers AS w
LEFT JOIN Positions AS p ON p.position_id = w.position_id
LEFT JOIN Roles     AS r ON r.role_id     = p.role_id
LEFT JOIN Accounts  AS a ON a.worker_id   = w.worker_id;

DROP TRIGGER IF EXISTS trg_history_bi;
DROP TRIGGER IF EXISTS trg_history_ai;
DROP TRIGGER IF EXISTS trg_return_bi;
DROP TRIGGER IF EXISTS trg_return_ai;
DROP TRIGGER IF EXISTS trg_purchases_received_au;

DELIMITER //

CREATE TRIGGER trg_history_bi
BEFORE INSERT ON History_receipts
FOR EACH ROW
BEGIN
    DECLARE v_amount  INT;
    DECLARE v_status  VARCHAR(20);
    DECLARE v_barcode CHAR(13);
    DECLARE v_brand   VARCHAR(50);

    SELECT amount, status, barcode, brand_name
      INTO v_amount, v_status, v_barcode, v_brand
      FROM Shop_storage WHERE product_id = NEW.product_id;

    IF v_status = 'Продано' OR COALESCE(v_amount, 0) < NEW.amount_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Недостатньо товару на складі';
    END IF;

    SET NEW.barcode_id    = v_barcode,
        NEW.brand_name_id = v_brand;

    SELECT worker_id, payment_method, status_product
      INTO @t_worker, @t_payment, @t_status
      FROM Cash_register_receipt WHERE receipt_number = NEW.receipt_number_id;
    SET NEW.worker_id         = @t_worker,
        NEW.payment_method_id = @t_payment,
        NEW.status_product    = @t_status;
END //

CREATE TRIGGER trg_history_ai
AFTER INSERT ON History_receipts
FOR EACH ROW
BEGIN
    UPDATE Shop_storage
       SET amount = amount - NEW.amount_id,
           status = IF(amount = 0, 'Продано', status)
     WHERE product_id = NEW.product_id;
END //

CREATE TRIGGER trg_return_bi
BEFORE INSERT ON Product_return
FOR EACH ROW
BEGIN
    DECLARE v_status   VARCHAR(20);
    DECLARE v_sold_at  DATETIME;
    DECLARE v_total    DECIMAL(12,2);

    SELECT r.status_product, r.sale_date, ROUND(SUM(h.amount_id * h.new_price_id), 2)
      INTO v_status, v_sold_at, v_total
      FROM Cash_register_receipt AS r
      JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
     WHERE r.receipt_number = NEW.receipt_number_id
     GROUP BY r.receipt_number, r.status_product, r.sale_date;

    IF v_status = 'Повернено' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Цей чек уже повернено';
    END IF;
    IF NEW.cost > v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Сума повернення більша за суму чека';
    END IF;
    SET NEW.cost_date = COALESCE(NEW.cost_date, v_sold_at);
END //

CREATE TRIGGER trg_return_ai
AFTER INSERT ON Product_return
FOR EACH ROW
BEGIN
    UPDATE Cash_register_receipt SET status_product = 'Повернено'
     WHERE receipt_number = NEW.receipt_number_id;

    UPDATE Shop_storage AS s
      JOIN History_receipts AS h ON h.product_id = s.product_id
       SET s.amount = s.amount + h.amount_id,
           s.status = IF(s.status = 'Продано', 'Новий', s.status)
     WHERE h.receipt_number_id = NEW.receipt_number_id;

    UPDATE History_receipts SET status_product = 'Повернено'
     WHERE receipt_number_id = NEW.receipt_number_id;
END //

CREATE TRIGGER trg_purchases_received_au
AFTER UPDATE ON Purchases
FOR EACH ROW
BEGIN
    IF OLD.status = 'Очікується' AND NEW.status = 'Отримано' THEN
        UPDATE Shop_storage AS s
          JOIN Purchase_items AS pi ON pi.barcode_id = s.barcode
           SET s.amount = COALESCE(s.amount, 0) + pi.quantity,
               s.status = IF(s.status = 'Продано', 'Новий', s.status)
         WHERE pi.purchase_id = NEW.purchase_id;
    END IF;
END //

DROP PROCEDURE IF EXISTS sp_checkout //
DROP PROCEDURE IF EXISTS sp_return //

CREATE PROCEDURE sp_checkout(
    IN  p_worker_id  INT,
    IN  p_payment    VARCHAR(10),
    OUT p_receipt_id INT)
BEGIN
    DECLARE v_items    INT;
    DECLARE v_card     BOOLEAN;
    DECLARE v_done     BOOLEAN DEFAULT FALSE;
    DECLARE v_barcode  CHAR(13);
    DECLARE v_qty      INT;
    DECLARE v_discount INT;
    DECLARE v_pid      INT;
    DECLARE v_price    DECIMAL(10,2);
    DECLARE cur_cart CURSOR FOR
        SELECT barcode_id, COALESCE(amount_id, 1), COALESCE(discount, 0) FROM Cash_register ORDER BY number;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_receipt_id = NULL;
        RESIGNAL;
    END;

    SELECT COUNT(*), COALESCE(MAX(card = 'Присутня'), FALSE)
      INTO v_items, v_card FROM Cash_register;
    IF v_items = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Чек порожній: додайте товари';
    END IF;

    START TRANSACTION;

    INSERT INTO Cash_register_receipt (sale_date, payment_method, discount_card, worker_id, status_product)
    VALUES (NOW(), COALESCE(p_payment, 'Готівка'), v_card, p_worker_id, 'Оплачено');
    SET p_receipt_id = LAST_INSERT_ID();

    OPEN cur_cart;
    cart_loop: LOOP
        FETCH cur_cart INTO v_barcode, v_qty, v_discount;
        IF v_done THEN LEAVE cart_loop; END IF;

        SELECT product_id, price INTO v_pid, v_price
          FROM Shop_storage WHERE barcode = v_barcode FOR UPDATE;

        INSERT INTO History_receipts (receipt_number_id, product_id, amount_id, price_id, new_price_id)
        VALUES (p_receipt_id, v_pid, v_qty, v_price, ROUND(v_price * (100 - v_discount) / 100, 2));
    END LOOP;
    CLOSE cur_cart;

    DELETE FROM Cash_register;
    COMMIT;
END //

CREATE PROCEDURE sp_return(
    IN  p_receipt INT,
    IN  p_last_name VARCHAR(50),
    IN  p_first_name VARCHAR(50),
    IN  p_middle_name VARCHAR(50),
    IN  p_address VARCHAR(100),
    IN  p_birthday DATE,
    IN  p_passport CHAR(9),
    IN  p_phone CHAR(13),
    IN  p_reason VARCHAR(100),
    IN  p_card VARCHAR(19),
    OUT p_return_id INT)
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_payment VARCHAR(10);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_return_id = NULL;
        RESIGNAL;
    END;

    SELECT ROUND(SUM(h.amount_id * h.new_price_id), 2), MAX(r.payment_method)
      INTO v_total, v_payment
      FROM Cash_register_receipt AS r
      JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
     WHERE r.receipt_number = p_receipt;

    IF v_total IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Чек з таким номером не знайдено';
    END IF;

    START TRANSACTION;
    INSERT INTO Product_return (receipt_number_id, last_name, first_name, middle_name, address, birthday,
                                number_passport, phone, description_return, cost, payment, number_card)
    VALUES (p_receipt, p_last_name, p_first_name, p_middle_name, p_address, p_birthday,
            p_passport, p_phone, p_reason, v_total, v_payment, p_card);
    SET p_return_id = LAST_INSERT_ID();
    COMMIT;
END //

DELIMITER ;

EXPLAIN
SELECT pi.purchase_id, pi.quantity, pi.price_id
FROM Purchase_items AS pi
WHERE pi.barcode_id = '4638746387238';

CREATE INDEX idx_pi_barcode ON Purchase_items (barcode_id);
ANALYZE TABLE Purchase_items;

EXPLAIN
SELECT pi.purchase_id, pi.quantity, pi.price_id
FROM Purchase_items AS pi
WHERE pi.barcode_id = '4638746387238';

DROP USER IF EXISTS 'fc_owner'@'localhost', 'fc_admin'@'localhost', 'fc_deputy'@'localhost',
                    'fc_cashier'@'localhost', 'fc_storekeeper'@'localhost';
DROP ROLE IF EXISTS 'app_owner', 'app_admin', 'app_deputy', 'app_cashier', 'app_storekeeper';

CREATE ROLE 'app_owner', 'app_admin', 'app_deputy', 'app_cashier', 'app_storekeeper';

GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE, SHOW VIEW ON new_shop.* TO 'app_owner';

GRANT SELECT ON new_shop.v_product_catalog TO 'app_admin';
GRANT SELECT ON new_shop.v_receipt_totals TO 'app_admin';
GRANT SELECT ON new_shop.v_worker_card TO 'app_admin';
GRANT SELECT ON new_shop.Shop_storage TO 'app_admin';
GRANT SELECT ON new_shop.Cash_register_receipt TO 'app_admin';
GRANT SELECT ON new_shop.History_receipts TO 'app_admin';
GRANT SELECT ON new_shop.Product_return TO 'app_admin';
GRANT SELECT ON new_shop.Suppliers TO 'app_admin';
GRANT SELECT ON new_shop.Promotions TO 'app_admin';
GRANT SELECT ON new_shop.Expenses TO 'app_admin';
GRANT SELECT ON new_shop.Positions TO 'app_admin';
GRANT SELECT (worker_id, worker_last_name, worker_first_name, worker_middle_name, position_id,
              worker_phone, worker_gmail, worker_start_work, worker_finish_work)
      ON new_shop.Workers TO 'app_admin';
GRANT SELECT, INSERT, UPDATE, DELETE ON new_shop.Purchases TO 'app_admin';
GRANT SELECT, INSERT, UPDATE, DELETE ON new_shop.Purchase_items TO 'app_admin';
GRANT SELECT, INSERT, UPDATE, DELETE ON new_shop.Work_shifts TO 'app_admin';
GRANT EXECUTE ON PROCEDURE new_shop.sp_return TO 'app_admin';
GRANT EXECUTE ON FUNCTION  new_shop.fn_money  TO 'app_admin';

GRANT SELECT ON new_shop.v_product_catalog TO 'app_deputy';
GRANT SELECT ON new_shop.v_receipt_totals TO 'app_deputy';
GRANT SELECT ON new_shop.History_receipts TO 'app_deputy';
GRANT SELECT ON new_shop.Purchases TO 'app_deputy';
GRANT SELECT ON new_shop.Purchase_items TO 'app_deputy';
GRANT SELECT ON new_shop.Suppliers TO 'app_deputy';
GRANT SELECT ON new_shop.Promotions  TO 'app_deputy';
GRANT SELECT ON new_shop.Work_shifts TO 'app_deputy';
GRANT SELECT (worker_id, worker_last_name, worker_first_name, worker_middle_name, position_id, worker_phone)
      ON new_shop.Workers TO 'app_deputy';
GRANT EXECUTE ON PROCEDURE new_shop.sp_return TO 'app_deputy';
GRANT EXECUTE ON FUNCTION  new_shop.fn_money  TO 'app_deputy';

-- Касир
GRANT SELECT ON new_shop.v_product_catalog TO 'app_cashier';
GRANT SELECT ON new_shop.Promotions TO 'app_cashier';
GRANT SELECT, INSERT, UPDATE, DELETE ON new_shop.Cash_register TO 'app_cashier';
GRANT EXECUTE ON PROCEDURE new_shop.sp_checkout TO 'app_cashier';
GRANT EXECUTE ON PROCEDURE new_shop.sp_return   TO 'app_cashier';
GRANT EXECUTE ON FUNCTION  new_shop.fn_money    TO 'app_cashier';

-- Працівник складу
GRANT SELECT ON new_shop.v_product_catalog TO 'app_storekeeper';
GRANT SELECT, INSERT ON new_shop.Shop_storage TO 'app_storekeeper';
GRANT SELECT ON new_shop.Purchase_items TO 'app_storekeeper';
GRANT SELECT ON new_shop.Suppliers TO 'app_storekeeper';
GRANT SELECT, UPDATE (status) ON new_shop.Purchases TO 'app_storekeeper';

-- Користувачі 
CREATE USER 'fc_owner'@'localhost' IDENTIFIED BY 'Owner#2026' DEFAULT ROLE 'app_owner';
CREATE USER 'fc_admin'@'localhost' IDENTIFIED BY 'Admin#2026' DEFAULT ROLE 'app_admin';
CREATE USER 'fc_deputy'@'localhost' IDENTIFIED BY 'Deputy#2026' DEFAULT ROLE 'app_deputy';
CREATE USER 'fc_cashier'@'localhost' IDENTIFIED BY 'Cashier#2026' DEFAULT ROLE 'app_cashier';
CREATE USER 'fc_storekeeper'@'localhost' IDENTIFIED BY 'Storekeeper#2026' DEFAULT ROLE 'app_storekeeper';

GRANT 'app_owner' TO 'fc_owner'@'localhost';
GRANT 'app_admin' TO 'fc_admin'@'localhost';
GRANT 'app_deputy' TO 'fc_deputy'@'localhost';
GRANT 'app_cashier' TO 'fc_cashier'@'localhost';
GRANT 'app_storekeeper' TO 'fc_storekeeper'@'localhost';

SET DEFAULT ROLE 'app_owner' TO 'fc_owner'@'localhost';
SET DEFAULT ROLE 'app_admin' TO 'fc_admin'@'localhost';
SET DEFAULT ROLE 'app_deputy' TO 'fc_deputy'@'localhost';
SET DEFAULT ROLE 'app_cashier' TO 'fc_cashier'@'localhost';
SET DEFAULT ROLE 'app_storekeeper' TO 'fc_storekeeper'@'localhost';

SHOW GRANTS FOR 'fc_cashier'@'localhost' USING 'app_cashier';

SELECT receipt_id, DATE_FORMAT(sold_at, '%d.%m.%Y %H:%i') AS sold_at, cashier_name,
       items_qty, fn_money(total) AS total, fn_money(returned_total) AS returned, fn_money(net_total) AS net, status
FROM v_receipt_totals
WHERE sold_at >= '2026-11-02' AND sold_at < '2026-11-03'
ORDER BY receipt_id;

SELECT product_id, barcode, category, brand_name, amount, price, promotion_name, promo_price, stock_state
FROM v_product_catalog
WHERE brand_name IN ('Zara', 'Bershka')
ORDER BY product_id;

SELECT worker_id, full_name, position_name, role_name, login, work_status, shifts_total
FROM v_worker_card
ORDER BY worker_id;
