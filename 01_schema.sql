DROP DATABASE IF EXISTS new_shop;
CREATE DATABASE new_shop CHARACTER SET utf8mb4;
USE new_shop;

CREATE TABLE Screens (
    screen_id   INT NOT NULL PRIMARY KEY,
    screen_name VARCHAR(60) NOT NULL
) ENGINE = InnoDB;

CREATE TABLE Suppliers (
    number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    supplier_last_name VARCHAR(50),
    supplier_first_name VARCHAR(50),
    supplier_middle_name VARCHAR(50),
    brand_name VARCHAR(50)UNIQUE,
    supplier_phone CHAR(13),
    supplier_gmail VARCHAR(50),
    country VARCHAR(15),
    supplier_start_work DATE,
    supplier_finish_work DATE,
    supplier_salary DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_suppliers_salary CHECK (supplier_salary >= 0)
) ENGINE = InnoDB;

CREATE TABLE Shop_storage (
    product_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    barcode CHAR(13) UNIQUE,
    category   ENUM('Шорти','Спідниця','Штани','Футболка','Светр','Блузка','Кофта','Сорочка','Піджак','Куртка','Плаття'),
    brand_name VARCHAR(50),
    human ENUM('Чоловічий','Жіночий'),
    color      ENUM('Червоний','Оранжевий','Жовтий','Зелений','Голубий','Синій','Розовий','Сірий','Чорний','Білий','Коричневий'),
    size ENUM('XXS','XS','S','M','L','XL'),
    amount INT,
    price DECIMAL(10,2) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    status ENUM('Акційний','Новий','Продано'),
    added_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_storage_brand FOREIGN KEY (brand_name) REFERENCES Suppliers(brand_name)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_products_price      CHECK (price >= 0),
    CONSTRAINT chk_products_cost_price CHECK (cost_price >= 0),
    CONSTRAINT chk_products_amount     CHECK (amount >= 0)
) ENGINE = InnoDB;

CREATE TABLE Roles (
    role_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(30) NOT NULL UNIQUE
) ENGINE = InnoDB;

CREATE TABLE Role_screens (
    role_id INT NOT NULL,
    screen_id INT NOT NULL,
    PRIMARY KEY (role_id, screen_id),
    CONSTRAINT fk_rs_role FOREIGN KEY (role_id) REFERENCES Roles(role_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_rs_screen FOREIGN KEY (screen_id) REFERENCES Screens(screen_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Positions (
    position_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    position_name VARCHAR(40) NOT NULL UNIQUE,
    role_id INT NOT NULL,
    CONSTRAINT fk_positions_role FOREIGN KEY (role_id) REFERENCES Roles(role_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Workers (
    worker_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_last_name VARCHAR(50) NOT NULL,
    worker_first_name VARCHAR(50) NOT NULL,
    worker_middle_name VARCHAR(50) NOT NULL,
    position_id INT,
    worker_phone CHAR(13),
    worker_gmail VARCHAR(50),
    worker_address VARCHAR(150) NULL,
    worker_start_work DATE,
    worker_finish_work DATE,
    worker_salary DECIMAL(10,2) NOT NULL,
    birth_date DATE,
    passport_number CHAR(9) NOT NULL UNIQUE,
    CONSTRAINT chk_workers_salary CHECK (worker_salary >= 0),
    CONSTRAINT chk_worker_start_work CHECK (worker_finish_work IS NULL OR worker_finish_work >= worker_start_work),
    CONSTRAINT fk_workers_position FOREIGN KEY (position_id) REFERENCES Positions(position_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Accounts (
    account_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_id INT NOT NULL UNIQUE,
    login VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    is_active  BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_accounts_worker FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Cash_register (
    number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    barcode_id CHAR(13),
    brand_name_id VARCHAR(50),
    amount_id INT,
    new_price DECIMAL(10,2),
    discount INT,
    card ENUM('Присутня','Немає'),
    discount_existence ENUM('Є','Немає'),
    CONSTRAINT fk_cash_barcode FOREIGN KEY (barcode_id) REFERENCES Shop_storage(barcode)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_cash_brand FOREIGN KEY (brand_name_id) REFERENCES Suppliers(brand_name)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Cash_register_receipt (
    receipt_number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    sale_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    discount_id INT,
    new_price_id DECIMAL(10,2),
    amount_id INT,
    payment_method ENUM('Готівка','Картка') NULL DEFAULT 'Готівка',
    discount_card BOOLEAN NOT NULL DEFAULT FALSE,
    worker_id INT NOT NULL,
    status_product ENUM('Оплачено','Повернено') DEFAULT 'Оплачено',
    CONSTRAINT fk_receipt_worker FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE History_receipts (
    number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    receipt_number_id INT NOT NULL,
    status_product ENUM('Оплачено','Повернено') DEFAULT 'Оплачено',
    worker_id INT NULL,
    payment_method_id ENUM('Готівка','Картка') NULL,
    product_id INT NOT NULL,
    barcode_id CHAR(13),
    brand_name_id VARCHAR(50),
    amount_id INT,
    price_id DECIMAL(10,2) NOT NULL,
    new_price_id DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(12,2) GENERATED ALWAYS AS (ROUND(amount_id * new_price_id, 2)) STORED,
    CONSTRAINT uq_receipt_product UNIQUE (receipt_number_id, product_id),
    CONSTRAINT chk_item_amount CHECK (amount_id > 0),
    CONSTRAINT chk_item_price CHECK (price_id >= 0),
    CONSTRAINT chk_item_discount CHECK (new_price_id >= 0 AND new_price_id <= price_id),
    CONSTRAINT fk_history_receipt FOREIGN KEY (receipt_number_id) REFERENCES Cash_register_receipt(receipt_number)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_history_barcode FOREIGN KEY (barcode_id) REFERENCES Shop_storage(barcode)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_history_brand FOREIGN KEY (brand_name_id) REFERENCES Suppliers(brand_name)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_worker_id FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_worker_product_id FOREIGN KEY (product_id) REFERENCES Shop_storage(product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Product_return (
    return_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    receipt_number_id INT NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50) NOT NULL,
    address VARCHAR(100) NOT NULL,
    birthday DATE NOT NULL,
    number_passport CHAR(9) NOT NULL,
    phone CHAR(13) NOT NULL,
    description_return VARCHAR(100) NOT NULL,
    admin_name VARCHAR(50) NOT NULL DEFAULT 'Андріїшин Діана Василівна',
    cost DECIMAL(10,2) NOT NULL,
    cost_date DATETIME UNIQUE,
    return_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment ENUM('Готівка','Картка') NOT NULL,
    number_card VARCHAR(19) NULL,
    CONSTRAINT chk_cost CHECK (cost >= 0),
    CONSTRAINT chk_payment CHECK (payment = 'Готівка' OR number_card IS NOT NULL),
    CONSTRAINT fk_return_receipt FOREIGN KEY (receipt_number_id) REFERENCES Cash_register_receipt(receipt_number)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Promotions (
    promotion_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    promotion_name VARCHAR(100) NOT NULL,
    discount_type ENUM('Відсоток','Фіксована сума') NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    category_id    ENUM('Шорти','Спідниця','Штани','Футболка','Светр','Блузка','Кофта','Сорочка','Піджак','Куртка','Плаття') NULL,
    supplier_id INT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CONSTRAINT chk_promo_value CHECK (
        (discount_type = 'Відсоток' AND discount_value BETWEEN 1 AND 90)
        OR (discount_type = 'Фіксована сума' AND discount_value > 0)),
    CONSTRAINT chk_promo_target CHECK (category_id IS NOT NULL OR supplier_id IS NOT NULL),
    CONSTRAINT chk_promo_dates  CHECK (end_date >= start_date),
    CONSTRAINT fk_promo_supplier FOREIGN KEY (supplier_id) REFERENCES Suppliers(number)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Store_hours (
    weekday INT NOT NULL PRIMARY KEY,
    open_time TIME NOT NULL,
    close_time TIME NOT NULL,
    CONSTRAINT chk_store_weekday CHECK (weekday BETWEEN 1 AND 7),
    CONSTRAINT chk_store_time CHECK (close_time > open_time)
) ENGINE = InnoDB;

CREATE TABLE Expenses (
    expense_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    expense_date DATE NOT NULL,
    description VARCHAR(100) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_expense_amount CHECK (amount >= 0)
) ENGINE = InnoDB;

CREATE TABLE Work_shifts (
    shift_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_id INT NOT NULL,
    shift_date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    CONSTRAINT uq_shift UNIQUE (worker_id, shift_date),
    CONSTRAINT chk_shift_time CHECK (end_time > start_time),
    CONSTRAINT fk_shifts_worker FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Purchases (
    purchase_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    supplier_id INT NOT NULL,
    status ENUM('Очікується','Отримано') NOT NULL DEFAULT 'Очікується',
    CONSTRAINT fk_purchases_supplier FOREIGN KEY (supplier_id) REFERENCES Suppliers(number)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE Purchase_items (
    purchase_item_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    purchase_id INT NOT NULL,
    barcode_id CHAR(13) NOT NULL,
    category  ENUM('Шорти','Спідниця','Штани','Футболка','Светр','Блузка','Кофта','Сорочка','Піджак','Куртка','Плаття') NULL,
    brand_name_id VARCHAR(50),
    human ENUM('Чоловічий','Жіночий'),
    color ENUM('Червоний','Оранжевий','Жовтий','Зелений','Голубий','Синій','Розовий','Сірий','Чорний','Білий','Коричневий'),
    size ENUM('XXS','XS','S','M','L','XL'),
    quantity INT NOT NULL,
    price_id DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(12,2) GENERATED ALWAYS AS (ROUND(quantity * price_id, 2)) STORED,
    CONSTRAINT chk_pi_qty CHECK (quantity > 0),
    CONSTRAINT chk_pi_price_id CHECK (price_id >= 0),
    CONSTRAINT fk_pi_purchase FOREIGN KEY (purchase_id) REFERENCES Purchases(purchase_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE INDEX idx_receipt_sale_date ON Cash_register_receipt (sale_date);
CREATE INDEX idx_storage_category_status ON Shop_storage (category, status);
CREATE INDEX idx_purchases_created_at ON Purchases (created_at);
CREATE INDEX idx_expenses_date ON Expenses (expense_date);
