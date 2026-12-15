SET NAMES utf8mb4;
DROP DATABASE IF EXISTS new_shop;
CREATE DATABASE new_shop CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE new_shop;

CREATE TABLE roles (
    role_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(40) NOT NULL UNIQUE
) ENGINE = InnoDB;

CREATE TABLE screens (
    screen_id INT NOT NULL PRIMARY KEY,
    screen_code VARCHAR(4) NOT NULL UNIQUE,
    screen_name VARCHAR(60) NOT NULL
) ENGINE = InnoDB;

CREATE TABLE role_screens (
    role_id INT NOT NULL,
    screen_id INT NOT NULL,
    PRIMARY KEY (role_id, screen_id),
    CONSTRAINT fk_role_screens_role FOREIGN KEY (role_id) REFERENCES roles (role_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_role_screens_screen FOREIGN KEY (screen_id) REFERENCES screens (screen_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE positions (
    position_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    position_name VARCHAR(40) NOT NULL UNIQUE,
    role_id INT NOT NULL,
    CONSTRAINT fk_positions_role FOREIGN KEY (role_id) REFERENCES roles (role_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE workers (
    worker_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50) NULL,
    position_id INT NOT NULL,
    phone CHAR(13) NOT NULL UNIQUE,
    email VARCHAR(80) NOT NULL UNIQUE,
    address VARCHAR(150) NOT NULL,
    birth_date DATE NOT NULL,
    passport_number CHAR(9) NOT NULL UNIQUE,
    hire_date DATE NOT NULL,
    dismissal_date DATE NULL,
    salary DECIMAL(10,2) NOT NULL,
    CONSTRAINT fk_workers_position FOREIGN KEY (position_id) REFERENCES positions (position_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_workers_phone CHECK (phone REGEXP '^\\+380[0-9]{9}$'),
    CONSTRAINT chk_workers_passport CHECK (passport_number REGEXP '^[0-9]{9}$'),
    CONSTRAINT chk_workers_salary CHECK (salary >= 0),
    CONSTRAINT chk_workers_dates CHECK (dismissal_date IS NULL OR dismissal_date >= hire_date)
) ENGINE = InnoDB;

CREATE TABLE accounts (
    account_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_id INT NOT NULL UNIQUE,
    login VARCHAR(50) NOT NULL UNIQUE,
    password_salt CHAR(16) NOT NULL,
    password_hash CHAR(64) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at DATETIME NULL,
    CONSTRAINT fk_accounts_worker FOREIGN KEY (worker_id) REFERENCES workers (worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_accounts_hash  CHECK (password_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE = InnoDB;

CREATE TABLE store_hours (
    weekday TINYINT NOT NULL PRIMARY KEY,
    open_time TIME NOT NULL,
    close_time TIME NOT NULL,
    CONSTRAINT chk_store_hours_day  CHECK (weekday BETWEEN 1 AND 7),
    CONSTRAINT chk_store_hours_time CHECK (close_time > open_time)
) ENGINE = InnoDB;

CREATE TABLE work_shifts (
    shift_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_id INT NOT NULL,
    shift_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    UNIQUE KEY uq_work_shifts_worker_day (worker_id, shift_date),
    CONSTRAINT fk_work_shifts_worker FOREIGN KEY (worker_id) REFERENCES workers (worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_work_shifts_time CHECK (end_time > start_time)
) ENGINE = InnoDB;

CREATE TABLE suppliers (
    supplier_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    company_name VARCHAR(80) NOT NULL UNIQUE,
    contact_last_name VARCHAR(50) NOT NULL,
    contact_first_name VARCHAR(50) NOT NULL,
    contact_middle_name VARCHAR(50) NULL,
    phone CHAR(13) NOT NULL UNIQUE,
    email VARCHAR(80) NOT NULL UNIQUE,
    country VARCHAR(40) NOT NULL,
    contract_start DATE NOT NULL,
    contract_end DATE NULL,
    contract_amount DECIMAL(12,2) NOT NULL,
    CONSTRAINT chk_suppliers_phone CHECK (phone REGEXP '^\\+[0-9]{11,12}$'),
    CONSTRAINT chk_suppliers_amount CHECK (contract_amount >= 0),
    CONSTRAINT chk_suppliers_dates CHECK (contract_end IS NULL OR contract_end >= contract_start)
) ENGINE = InnoDB;

CREATE TABLE brands (
    brand_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    brand_name VARCHAR(50) NOT NULL UNIQUE,
    supplier_id INT NOT NULL,
    CONSTRAINT fk_brands_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers (supplier_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE products (
    product_id INT  NOT NULL AUTO_INCREMENT PRIMARY KEY,
    barcode CHAR(13) NOT NULL UNIQUE,
    brand_id INT NOT NULL,
    category    ENUM('Шорти','Спідниця','Штани','Футболка','Светр','Блузка','Кофта',
                     'Сорочка','Піджак','Куртка','Плаття') NOT NULL,
    gender ENUM('Чоловічий','Жіночий') NOT NULL,
    color       ENUM('Червоний','Оранжевий','Жовтий','Зелений','Голубий','Синій','Рожевий',
                     'Сірий','Чорний','Білий','Коричневий','Бежевий') NOT NULL,
    size ENUM('XXS','XS','S','M','L','XL','XXL') NOT NULL,
    quantity INT NOT NULL DEFAULT 0,
    price DECIMAL(10,2) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    added_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_products_brand FOREIGN KEY (brand_id) REFERENCES brands (brand_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_products_barcode CHECK (barcode REGEXP '^[0-9]{13}$'),
    CONSTRAINT chk_products_quantity CHECK (quantity >= 0),
    CONSTRAINT chk_products_price CHECK (price > 0 AND cost_price > 0)
) ENGINE = InnoDB;

CREATE TABLE promotions (
    promotion_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    promotion_name VARCHAR(100) NOT NULL,
    discount_pct DECIMAL(5,2) NOT NULL,
    category        ENUM('Шорти','Спідниця','Штани','Футболка','Светр','Блузка','Кофта',
                         'Сорочка','Піджак','Куртка','Плаття') NULL,
    brand_id INT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CONSTRAINT fk_promotions_brand FOREIGN KEY (brand_id) REFERENCES brands (brand_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_promotions_pct CHECK (discount_pct BETWEEN 1 AND 90),
    CONSTRAINT chk_promotions_dates CHECK (end_date >= start_date)
) ENGINE = InnoDB;

CREATE TABLE cart_items (
    cart_item_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    cashier_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    added_at DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_cart_items_cashier_product (cashier_id, product_id),
    CONSTRAINT fk_cart_items_cashier FOREIGN KEY (cashier_id) REFERENCES workers (worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_cart_items_product FOREIGN KEY (product_id) REFERENCES products (product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_cart_items_qty CHECK (quantity > 0)
) ENGINE = InnoDB;

CREATE TABLE receipts (
    receipt_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    sale_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cashier_id INT NOT NULL,
    payment_method ENUM('Готівка','Картка') NOT NULL,
    has_discount_card BOOLEAN   NOT NULL DEFAULT FALSE,
    status ENUM('Оплачено','Частково повернено','Повернено') NOT NULL DEFAULT 'Оплачено',
    CONSTRAINT fk_receipts_cashier FOREIGN KEY (cashier_id) REFERENCES workers (worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE receipt_items (
    receipt_item_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    receipt_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    discount_pct DECIMAL(5,2) NOT NULL DEFAULT 0,
    promotion_id INT NULL,
    returned_qty INT NOT NULL DEFAULT 0,
    line_total DECIMAL(12,2) GENERATED ALWAYS AS
                     (ROUND(quantity * unit_price * (100 - discount_pct) / 100, 2)) STORED,
    UNIQUE KEY uq_receipt_items_product (receipt_id, product_id),
    CONSTRAINT fk_receipt_items_receipt FOREIGN KEY (receipt_id) REFERENCES receipts (receipt_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_receipt_items_product FOREIGN KEY (product_id) REFERENCES products (product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_receipt_items_promotion FOREIGN KEY (promotion_id) REFERENCES promotions (promotion_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_receipt_items_qty CHECK (quantity > 0),
    CONSTRAINT chk_receipt_items_price CHECK (unit_price > 0),
    CONSTRAINT chk_receipt_items_discount CHECK (discount_pct BETWEEN 0 AND 90),
    CONSTRAINT chk_receipt_items_returned CHECK (returned_qty BETWEEN 0 AND quantity)
) ENGINE = InnoDB;

CREATE TABLE product_returns (
    return_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    receipt_id INT NOT NULL,
    return_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    customer_last_name VARCHAR(50) NOT NULL,
    customer_first_name VARCHAR(50) NOT NULL,
    customer_middle_name VARCHAR(50) NULL,
    customer_phone CHAR(13) NOT NULL,
    reason  VARCHAR(200) NOT NULL,
    refund_method ENUM('Готівка','Картка') NOT NULL,
    card_last4 CHAR(4) NULL,
    refund_amount DECIMAL(10,2) NOT NULL,
    processed_by INT NOT NULL,
    CONSTRAINT fk_product_returns_receipt FOREIGN KEY (receipt_id) REFERENCES receipts (receipt_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_product_returns_worker FOREIGN KEY (processed_by) REFERENCES workers (worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_product_returns_phone CHECK (customer_phone REGEXP '^\\+380[0-9]{9}$'),
    CONSTRAINT chk_product_returns_amount CHECK (refund_amount > 0),
    CONSTRAINT chk_product_returns_card CHECK (
        (refund_method = 'Готівка' AND card_last4 IS NULL) OR
        (refund_method = 'Картка' AND card_last4 IS NOT NULL AND card_last4 REGEXP '^[0-9]{4}$'))
) ENGINE = InnoDB;

CREATE TABLE return_items (
    return_id INT NOT NULL,
    receipt_item_id INT NOT NULL,
    quantity INT NOT NULL,
    PRIMARY KEY (return_id, receipt_item_id),
    CONSTRAINT fk_return_items_return FOREIGN KEY (return_id) REFERENCES product_returns (return_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_return_items_item FOREIGN KEY (receipt_item_id) REFERENCES receipt_items (receipt_item_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_return_items_qty CHECK (quantity > 0)
) ENGINE = InnoDB;

CREATE TABLE purchases (
    purchase_id INT  NOT NULL AUTO_INCREMENT PRIMARY KEY,
    supplier_id INT NOT NULL,
    created_by INT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    received_at DATETIME NULL,
    status ENUM('Очікується','Отримано','Скасовано') NOT NULL DEFAULT 'Очікується',
    CONSTRAINT fk_purchases_supplier FOREIGN KEY (supplier_id) REFERENCES suppliers (supplier_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_purchases_worker   FOREIGN KEY (created_by) REFERENCES workers (worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_purchases_received CHECK (
        (status = 'Отримано' AND received_at IS NOT NULL) OR
        (status <> 'Отримано' AND received_at IS NULL))
) ENGINE = InnoDB;

CREATE TABLE purchase_items (
    purchase_item_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    purchase_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(12,2) GENERATED ALWAYS AS (quantity * cost_price) STORED,
    UNIQUE KEY uq_purchase_items_product (purchase_id, product_id),
    CONSTRAINT fk_purchase_items_purchase FOREIGN KEY (purchase_id) REFERENCES purchases (purchase_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_purchase_items_product  FOREIGN KEY (product_id) REFERENCES products (product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_purchase_items_qty CHECK (quantity > 0),
    CONSTRAINT chk_purchase_items_price CHECK (cost_price > 0)
) ENGINE = InnoDB;

CREATE TABLE expenses (
    expense_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    expense_date DATE NOT NULL,
    category ENUM('Оренда','Комунальні послуги','Зарплата','Реклама','Обладнання','Інше') NOT NULL,
    description VARCHAR(150) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_expenses_amount CHECK (amount > 0)
) ENGINE = InnoDB;

CREATE INDEX idx_products_filter   ON products (category, gender, size);
CREATE INDEX idx_workers_name      ON workers (last_name, first_name);
CREATE INDEX idx_work_shifts_date  ON work_shifts (shift_date);
CREATE INDEX idx_purchases_status  ON purchases (status, created_at);

CREATE VIEW v_product_catalog AS
SELECT p.product_id, p.barcode, b.brand_id, b.brand_name, s.company_name AS supplier_name,
       p.category, p.gender, p.color, p.size, p.quantity, p.price, p.is_active, p.added_at,
       CASE WHEN p.quantity = 0 THEN 'Немає в наявності'
            WHEN p.quantity <= 3 THEN 'Закінчується'
            ELSE 'В наявності' END                               AS stock_status,
       ap.promotion_id, ap.promotion_name,
       COALESCE(ap.discount_pct, 0) AS promo_pct,
       ROUND(p.price * (100 - COALESCE(ap.discount_pct, 0)) / 100, 2) AS promo_price
FROM products p
JOIN brands b ON b.brand_id = p.brand_id
JOIN suppliers s ON s.supplier_id = b.supplier_id
LEFT JOIN LATERAL (
    SELECT pr.promotion_id, pr.promotion_name, pr.discount_pct
    FROM promotions pr
    WHERE CURRENT_DATE BETWEEN pr.start_date AND pr.end_date
      AND (pr.category IS NULL OR pr.category = p.category)
      AND (pr.brand_id IS NULL OR pr.brand_id = p.brand_id)
    ORDER BY pr.discount_pct DESC, pr.promotion_id
    LIMIT 1) ap ON TRUE;

CREATE VIEW v_sales_lines AS
SELECT i.receipt_item_id, i.receipt_id, r.sale_date, r.cashier_id, r.status AS receipt_status,
       i.product_id, p.barcode, b.brand_name, p.category, p.gender, p.color, p.size,
       i.quantity, i.returned_qty, i.quantity - i.returned_qty AS net_qty,
       i.unit_price, i.discount_pct, i.promotion_id, i.line_total,
       ROUND(i.line_total * (i.quantity - i.returned_qty) / i.quantity, 2) AS net_total
FROM receipt_items i
JOIN receipts r ON r.receipt_id = i.receipt_id
JOIN products p ON p.product_id = i.product_id
JOIN brands   b ON b.brand_id = p.brand_id;

CREATE VIEW v_receipt_totals AS
SELECT r.receipt_id, r.sale_date, r.cashier_id,
       CONCAT(w.last_name, ' ', LEFT(w.first_name, 1), '.') AS cashier_name,
       r.payment_method, r.has_discount_card, r.status,
       COUNT(i.receipt_item_id) AS positions_count,
       SUM(i.quantity) AS items_count,
       SUM(i.quantity * i.unit_price) AS subtotal,
       SUM(i.quantity * i.unit_price) - SUM(i.line_total) AS discount_amount,
       SUM(i.line_total) AS total,
       COALESCE(rt.returned_amount, 0) AS returned_amount,
       SUM(i.line_total) - COALESCE(rt.returned_amount, 0) AS net_total
FROM receipts r
JOIN workers w ON w.worker_id  = r.cashier_id
JOIN receipt_items i ON i.receipt_id = r.receipt_id
LEFT JOIN (SELECT receipt_id, SUM(refund_amount) AS returned_amount
           FROM product_returns GROUP BY receipt_id) rt ON rt.receipt_id = r.receipt_id
GROUP BY r.receipt_id, r.sale_date, r.cashier_id, w.last_name, w.first_name,
         r.payment_method, r.has_discount_card, r.status, rt.returned_amount;

CREATE VIEW v_worker_card AS
SELECT w.worker_id,
       CONCAT_WS(' ', w.last_name, w.first_name, w.middle_name) AS full_name,
       w.last_name, w.first_name, w.middle_name,
       w.position_id, ps.position_name, rl.role_name,
       w.phone, w.email, w.hire_date, w.dismissal_date,
       IF(w.dismissal_date IS NULL, 'Працює', 'Звільнений') AS employment_status,
       a.login, a.is_active, a.last_login_at
FROM workers w
JOIN positions ps ON ps.position_id = w.position_id
JOIN roles rl ON rl.role_id = ps.role_id
LEFT JOIN accounts a ON a.worker_id = w.worker_id;

CREATE VIEW v_purchase_summary AS
SELECT pu.purchase_id, pu.created_at, pu.received_at, pu.status,
       pu.supplier_id, s.company_name, pu.created_by,
       CONCAT(w.last_name, ' ', LEFT(w.first_name, 1), '.') AS created_by_name,
       COUNT(pi.purchase_item_id) AS positions_count,
       COALESCE(SUM(pi.quantity), 0) AS items_count,
       COALESCE(SUM(pi.line_total), 0) AS total_cost
FROM purchases pu
JOIN suppliers s ON s.supplier_id = pu.supplier_id
JOIN workers w ON w.worker_id = pu.created_by
LEFT JOIN purchase_items pi ON pi.purchase_id = pu.purchase_id
GROUP BY pu.purchase_id, pu.created_at, pu.received_at, pu.status, pu.supplier_id,
         s.company_name, pu.created_by, w.last_name, w.first_name;
