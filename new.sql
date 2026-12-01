DROP DATABASE IF EXISTS new_shop; 
CREATE DATABASE new_shop CHARACTER SET utf8mb4;
USE new_shop;

CREATE TABLE Screens (                                                                                    
    screen_id INT NOT NULL PRIMARY KEY,         
    screen_name VARCHAR(60) NOT NULL
);

create table Suppliers(                                                                                     
	number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    supplier_last_name VARCHAR(50),   -- Прізвище
    supplier_first_name VARCHAR(50),  -- Ім'я
    supplier_middle_name VARCHAR(50), -- По-батькові
    brand_name VARCHAR(50) UNIQUE,
    supplier_phone char(13),
    supplier_gmail varchar(50),
    country varchar(15),
    supplier_start_work date,
    supplier_finish_work date,
    supplier_salary DECIMAL(10,2) NOT NULL,
    
		CONSTRAINT chk_suppliers_salary CHECK (supplier_salary >= 0)
);

create table Shop_storage(                                                                                 
	product_id int NOT NULL AUTO_INCREMENT PRIMARY KEY ,
    barcode char(13) UNIQUE,
    category ENUM('Шорти', 'Спідниця', 'Штани', 'Футболка', 'Светр','Блузка','Кофта','Сорочка','Піджак', 'Куртка', 'Плаття'),
    brand_name varchar(50),
    human ENUM ('Чоловічий', 'Жіночий'),
    color ENUM ('Червоний', 'Оранжевий', 'Жовтий', 'Зелений','Голубий', 'Синій', 'Розовий', 'Сірий', 'Чорний', 'Білий', 'Коричневий'),
    size ENUM ('XXS', 'XS', 'S', 'M', 'L', 'XL'),
    amount int,
    price DECIMAL(10,2) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,            
    status ENUM ('Акційний', 'Новий', 'Продано'),
    added_at DATETIME DEFAULT CURRENT_TIMESTAMP,  
		
        CONSTRAINT fk_storage_brand
		FOREIGN KEY (brand_name) REFERENCES Suppliers(brand_name)
		ON DELETE RESTRICT ON UPDATE CASCADE,
		
        CONSTRAINT chk_products_price CHECK (price >= 0),  
        
		CONSTRAINT chk_products_cost_price  CHECK (cost_price >= 0),
        
		CONSTRAINT chk_products_amount CHECK (amount >= 0)
);

CREATE TABLE Roles (                                                     -- права в системі (що показувати в меню)
    role_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE Role_screens (                       --  які екрани доступні якій ролі 
    role_id INT NOT NULL,
    screen_id INT NOT NULL,
    PRIMARY KEY (role_id, screen_id),
    CONSTRAINT fk_rs_role FOREIGN KEY (role_id) REFERENCES Roles(role_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_rs_screen FOREIGN KEY (screen_id) REFERENCES Screens(screen_id) ON DELETE CASCADE ON UPDATE CASCADE
);

create table Positions (                                                                                      -- ПОСАДА 
    position_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    position_name VARCHAR(40) NOT NULL UNIQUE,
    role_id INT NOT NULL,     
    
		CONSTRAINT fk_positions_role
        FOREIGN KEY (role_id) REFERENCES Roles(role_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

create table Workers(                                                                                       -- ПРАЦІВНИКИ МАГАЗИНУ
	worker_id int NOT NULL AUTO_INCREMENT PRIMARY KEY,
	worker_last_name VARCHAR(50) NOT NULL,   -- Прізвище
    worker_first_name VARCHAR(50) NOT NULL,  -- Ім'я
    worker_middle_name VARCHAR(50) NOT NULL, -- По-батькові
    position_id int,
    worker_phone char(13),
    worker_gmail varchar(50),
    worker_address VARCHAR(150) NULL,
    worker_start_work date,
    worker_finish_work date,
    worker_salary DECIMAL(10,2) NOT NULL, 
    
		CONSTRAINT chk_workers_salary CHECK (worker_salary >= 0),
        
		CONSTRAINT chk_worker_start_work  CHECK (worker_finish_work IS NULL OR worker_finish_work >= worker_start_work),
        
		CONSTRAINT fk_workers_position
		FOREIGN KEY (position_id) REFERENCES Positions(position_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

ALTER TABLE Workers
ADD COLUMN birth_date DATE;

ALTER TABLE Workers
ADD COLUMN passport_number CHAR(9) NOT NULL UNIQUE;

CREATE TABLE Accounts (                                                                                     -- вхід у систему (Е1)
    account_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_id INT NOT NULL UNIQUE,        
    login VARCHAR(50) NOT NULL UNIQUE,         
    password VARCHAR(255) NOT NULL,                
    is_active BOOLEAN NOT NULL DEFAULT TRUE,  
    
		CONSTRAINT fk_accounts_worker
        FOREIGN KEY (worker_id) REFERENCES 	Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Cash_register (                                                                                -- КАСА
	number int NOT NULL AUTO_INCREMENT PRIMARY KEY,
    barcode_id char(13),
	brand_name_id varchar(50),
    amount_id int,                                         -- кількість позицій одного виду
    new_price DECIMAL(10,2),                                      -- "Сума" 
    discount int,                                          -- знижка(у відсотках)
    card ENUM ('Присутня','Немає'),                        -- є/нема картки на знижку
    discount_existence ENUM ('Є','Немає'),                 -- є/нема знижки
		CONSTRAINT fk_cash_barcode
        FOREIGN KEY (barcode_id) REFERENCES Shop_storage(barcode)
        ON DELETE RESTRICT ON UPDATE CASCADE,
        
		CONSTRAINT fk_cash_brand
        FOREIGN KEY (brand_name_id) REFERENCES Suppliers(brand_name)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Cash_register_receipt (                                                                        -- ЧЕК
    receipt_number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    sale_date DATETIME DEFAULT CURRENT_TIMESTAMP,  
    discount_id int,
    new_price_id DECIMAL(10,2),                                        -- ціна зі знижкою за 1 товар
    total_cost_id DECIMAL(10,2) NOT NULL DEFAULT 00.00,                              -- загальна сума (з знижкою)
	amount_id int,
    total_amount_id int not null,
    payment_method ENUM('Готівка', 'Картка') DEFAULT "Готівка" NULL, 
    discount_card BOOLEAN NOT NULL DEFAULT FALSE,               -- «Карта на знижку: присутня / немає»
    worker_id INT NOT NULL,       
    status_product ENUM("Оплачено", "Повернено") DEFAULT "Оплачено",  
    
		CONSTRAINT fk_receipt_worker
        FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

ALTER TABLE Cash_register_receipt
DROP COLUMN total_amount_id;

CREATE TABLE History_receipts (                                                                             -- ІСТОРІЯ ЧЕКІВ
	number INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    receipt_number_id INT NOT NULL,
    total_cost_id DECIMAL(10,2) NOT NULL,                               -- загальна сума (з знижкою)
    status_product ENUM("Оплачено", "Повернено") DEFAULT "Оплачено",
    -- КНОПКА "ПЕРЕГЛЯНУТИ":
    worker_id INT NOT NULL,
	payment_method_id ENUM('Готівка', 'Картка') NOT NULL,
    product_id int NOT NULL,
    barcode_id char(13), -- каса
	brand_name_id VARCHAR(50), -- чек
    amount_id int,
    price_id DECIMAL(10,2) NOT NULL,                                    -- ціна за одну позицію
	new_price_id DECIMAL(10,2) NOT NULL,                                -- ціна зі знижкою за 1 товар
    -- line_total DECIMAL(12,2) GENERATED ALWAYS AS (ROUND(amount_id * new_price_id, 2)) STORED,                            -- ПОТРІБНО ВИДАЛИТИ
    
		CONSTRAINT uq_receipt_product UNIQUE (receipt_number_id, product_id),
		CONSTRAINT chk_item_amount CHECK (amount_id > 0),
		CONSTRAINT chk_item_price CHECK (price_id >= 0),
        CONSTRAINT chk_item_discount CHECK (new_price_id >= 0 AND new_price_id <= price_id),
    
		CONSTRAINT fk_history_barcode
        FOREIGN KEY (barcode_id) REFERENCES Shop_storage(barcode)                                                
        ON DELETE RESTRICT ON UPDATE CASCADE,
        
		CONSTRAINT fk_history_brand
        FOREIGN KEY (brand_name_id) REFERENCES Suppliers(brand_name)
        ON DELETE RESTRICT ON UPDATE CASCADE,
        
        CONSTRAINT fk_worker_id
        FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,

        CONSTRAINT fk_worker_product_id
        FOREIGN KEY (product_id) REFERENCES Shop_storage(product_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);
ALTER TABLE History_receipts DROP COLUMN total_cost_id;
ALTER TABLE History_receipts MODIFY worker_id INT NULL;
ALTER TABLE History_receipts MODIFY payment_method_id ENUM('Готівка', 'Картка') NULL;

ALTER TABLE History_receipts
ADD COLUMN sale_date_id DATE;

create table Product_return(                                                                                -- ЗАЯВА НА ПОВЕРНЕННЯ ТОВАРУ
	return_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    receipt_number_id INT NOT NULL,                                                      -- прив'язка до номера чеку 
	last_name VARCHAR(50) NOT NULL,   -- Прізвище
    first_name VARCHAR(50) NOT NULL,  -- Ім'я
    middle_name VARCHAR(50) NOT NULL, -- По-батькові
    address VARCHAR(100) NOT NULL,
    birthday date NOT NULL,
    number_passport CHAR(9) NOT NULL,
    phone char(13) NOT NULL,
    description_return VARCHAR(100) NOT NULL,
    admin_name VARCHAR(50) DEFAULT 'Андріїшин Діана Василівна' NOT NULL,
    cost DECIMAL(10,2) NOT NULL,                                                                 -- прив'язка до чеку
    cost_date DATETIME UNIQUE,                                                              -- прив'язка до чеку 
    return_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ,
    payment ENUM ('Готівка', 'Картка') NOT NULL,
    number_card VARCHAR(19) NULL,                                                             -- ПРИВ'ЗКА ДО ЧЕКУ
        
		CONSTRAINT chk_cost CHECK (cost >= 0),
        
		CONSTRAINT chk_payment CHECK (payment = 'Готівка' OR number_card IS NOT NULL),
    
		CONSTRAINT fk_return_receipt
        FOREIGN KEY (receipt_number_id) REFERENCES Cash_register_receipt(receipt_number)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Promotions (                                                                                -- АКЦІЇ
    promotion_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    promotion_name VARCHAR(100) NOT NULL,
    discount_type ENUM('Відсоток','Фіксована сума') NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    category_id ENUM('Шорти', 'Спідниця', 'Штани', 'Футболка', 'Светр','Блузка','Кофта','Сорочка','Піджак', 'Куртка', 'Плаття') NULL,
    supplier_id INT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    
		CONSTRAINT chk_promo_value CHECK (
        (discount_type = 'Відсоток' AND discount_value BETWEEN 1 AND 90)
        OR (discount_type = 'Фіксована сума' AND discount_value > 0)),
        
		CONSTRAINT chk_promo_target CHECK (category_id IS NOT NULL OR supplier_id IS NOT NULL),
    
		CONSTRAINT chk_promo_dates  CHECK (end_date >= start_date),
        
		CONSTRAINT fk_promo_supplier FOREIGN KEY (supplier_id) REFERENCES Suppliers(number)  ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE Store_hours (                   
    weekday INT NOT NULL PRIMARY KEY,
    open_time TIME NOT NULL,
    close_time TIME NOT NULL,
    
		CONSTRAINT chk_store_weekday CHECK (weekday BETWEEN 1 AND 7),
		CONSTRAINT chk_store_time CHECK (close_time > open_time)
);

CREATE TABLE Expenses (                                                                                  -- ВИТРАТИ
    expense_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    expense_date DATE NOT NULL,
    description VARCHAR(100) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    
		CONSTRAINT chk_expense_amount CHECK (amount >= 0)
);

CREATE TABLE Work_shifts (                                                                          -- Робочий графік 
    shift_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    worker_id INT NOT NULL,
    shift_date DATE NOT NULL,    
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    
		CONSTRAINT uq_shift UNIQUE (worker_id, shift_date),
        
		CONSTRAINT chk_shift_time CHECK (end_time > start_time),
        
		CONSTRAINT fk_shifts_worker
        FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Purchases (                                                                                     -- ЗАКУПІВЛІ
    purchase_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,         -- №
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,    -- Дата
    supplier_id INT NOT NULL,                                    -- Постачальни/Бренд
    status ENUM('Очікується','Отримано') NOT NULL DEFAULT 'Очікується',
    
    CONSTRAINT fk_purchases_supplier FOREIGN KEY (supplier_id) REFERENCES Suppliers(number) ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Purchase_items (                                                                            -- "ДОДАТИ ЗАКУПІВЛЮ"
    purchase_item_id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    purchase_id INT NOT NULL,
    barcode_id CHAR(13) NOT NULL,                                -- «Шукати товар по штрихкоду»
    category ENUM('Шорти', 'Спідниця', 'Штани', 'Футболка', 'Светр','Блузка','Кофта','Сорочка','Піджак', 'Куртка', 'Плаття') NULL,                                    -- «Назва товару»
	brand_name_id varchar(50),
    human ENUM ('Чоловічий', 'Жіночий'),
    color ENUM ('Червоний', 'Оранжевий', 'Жовтий', 'Зелений','Голубий', 'Синій', 'Розовий', 'Сірий', 'Чорний', 'Білий', 'Коричневий'),
    size ENUM ('XXS', 'XS', 'S', 'M', 'L', 'XL'),
    quantity INT NOT NULL,                                      
    price_id DECIMAL(10,2) NOT NULL,                        
    line_total DECIMAL(12,2) GENERATED ALWAYS AS (ROUND(quantity * price_id, 2)) STORED,  -- Загальна ціна
    
		CONSTRAINT chk_pi_qty  CHECK (quantity > 0),
		CONSTRAINT chk_pi_price_id CHECK (price_id >= 0),
		CONSTRAINT fk_pi_purchase FOREIGN KEY (purchase_id) REFERENCES Purchases(purchase_id)  ON DELETE CASCADE  ON UPDATE CASCADE
);

CREATE INDEX idx_receipt_sale_date
    ON Cash_register_receipt (sale_date);
    
CREATE INDEX idx_storage_category_status   -- фільтри складу та проданих товарів
    ON Shop_storage (category, status);    
    
CREATE INDEX idx_purchases_created_at    -- список закупівель за період
    ON Purchases (created_at);
    
CREATE INDEX idx_expenses_date              -- витрати у місячній статистиці
    ON Expenses (expense_date);
    
SHOW TABLES;
INSERT INTO Suppliers (supplier_last_name, supplier_first_name, supplier_middle_name, brand_name, supplier_phone, supplier_gmail, country, supplier_start_work, supplier_salary) VALUES
 ('Бондаренко','Олексій','Тарасович',     'Stradivarius', '+380987654321','oleksiy.bond@gmail.com',       'Іспанія',   '2025-09-21', 17000),
 ('Ковальчук', 'Олена',  'Ігорівна',      'Nike',         '+380671234567','o.kovalchuk@nike-supply.com',  'В''єтнам',  '2025-07-07', 18000),
 ('Шевченко',  'Андрій', 'Володимирович', 'Zara',         '+380934567890','a.shevchenko@inditex.ua',      'Португалія','2020-06-05', 17700),
 ('Мельник',   'Ірина',  'Василівна',     'Bershka',      '+380683216549','i.melnyk@fashion-logistics.com','Туреччина','2021-08-04', 13000),
 ('Ткаченко',  'Дмитро', 'Олександрович', 'Lacoste',      '+380951472583','d.tkachenko@lacoste.fr',       'Франція',   '2024-11-23', 20000),
 ('Кравченко', 'Наталія','Миколаївна',    'Oysho',        '+380738529630','n.kravchenko@oysho-trade.com', 'Китай',     '2023-12-12', 19000),
 ('Бойко',     'Сергій', 'Петрович',      'Massimo Dutti','+380976543210','s.boyko@dutti-group.com',      'Італія',    '2026-05-11', 22000),
 ('Лисенко',   'Марія',  'Сергіївна',     'Puma',         '+380683216549','m.lysenko@puma-distrib.com',   'Бангладеш', '2024-08-31', 18000);
 
    
insert into Shop_storage(barcode, category, brand_name, human, color, size, amount, price ,cost_price, status) values
	('2049763927100', 'Штани', 'Bershka', 'Чоловічий', 'Чорний', 'M', 20, 799.00, 500.00,'Акційний'),
    ('2057830282225', 'Футболка', 'Nike', 'Жіночий', 'Розовий', 'S', 12, 799.00, 500.00, 'Акційний'),
    ('2615493293404', 'Кофта', 'Lacoste', 'Жіночий', 'Розовий', 'S', 12, 799.00, 500.00,'Акційний'),
    ('6583729038372', 'Піджак', 'Zara', 'Чоловічий', 'Коричневий', 'L', 5, 1599.00,1200.00, 'Новий'),
    ('8649372947362', 'Плаття', 'Bershka', 'Жіночий', 'Червоний', 'XS', 11, 699.00, 300.00,'Акційний'),
    ('6749274927648', 'Светр', 'Oysho', 'Чоловічий', 'Зелений', 'XS', 7, 999.00, 670.00,'Акційний'),
    ('6342840264842', 'Шорти', 'Zara', 'Чоловічий', 'Синій', 'S', 4, 1399.00,1000.00, 'Акційний'),
    ('2163926490472', 'Сорочка', 'Massimo Dutti', 'Жіночий', 'Білий', 'XL', 13, 1299.00,1000.00, 'Акційний'),
    ('1478394726483', 'Спідниця', 'Stradivarius', 'Жіночий', 'Голубий', 'XXS', 2, 999.00, 780.00, 'Новий'),
    ('9262745274932', 'Куртка', 'Stradivarius', 'Чоловічий', 'Чорний', 'M', 6, 1799.00, 1500.00,'Новий'),
    ('1267647641552', 'Блузка', 'Zara', 'Жіночий', 'Чорний', 'M', 1, 599.00,450.00, 'Продано'),
    ('6785674534587', 'Кофта', 'Massimo Dutti', 'Чоловічий', 'Сірий', 'L', 2, 1899.00, 1560.00, 'Продано'),
    ('1321321432546', 'Светр', 'Bershka', 'Жіночий', 'Жовтий', 'L', 7, 2499.00,2000.00, 'Новий'),
    ('8948587548342', 'Штани', 'Zara',    'Жіночий', 'Чорний', 'M', 9,  1499.00, 1220.00,'Акційний'),
    ('5909958687533', 'Шорти', 'Bershka', 'Жіночий', 'Білий',  'M', 8,   799.00, 720.00,'Новий'),
    ('8726244636140', 'Спідниця', 'Oysho',   'Жіночий', 'Синій',  'M', 10,  599.00,470.00, 'Новий');

insert into Shop_storage(barcode, category, brand_name, human, color, size, amount, price ,cost_price, status) values
	('9524235524233', 'Спідниця', 'Massimo Dutti', 'Жіночий', 'Зелений', 'L', 4, 899.00, 690.00,'Новий'),
	('3124334213321', 'Футболка','Lacoste', 'Чоловічий', 'Чорний', 'M', 3, 1799.00, 1520.00,'Новий'),
	('3254354352234', 'Шорти', 'Oysho', 'Жіночий', 'Синій', 'S', 10, 699.00, 420.00,'Акційний'),
	('8908978978987', 'Куртка', 'Bershka', 'Чоловічий', 'Білий', 'XL', 8,  1899.00, 1720.00,'Акційний');
    
INSERT INTO Cash_register (
    barcode_id,
    brand_name_id,
    amount_id,
    discount,
    card,
    discount_existence
) VALUES
    ('2057830282225','Nike', 1 , 15 , 'Присутня', 'Є'),
    ('1478394726483','Stradivarius', 1, 15, 'Присутня', 'Є');

INSERT INTO Roles (role_name) VALUES
 ('Власник'), ('Адміністратор'), ('Заступник адміністратора'), ('Касир'), ('Працівник складу'), ('Продавець-консультант'), ('Без доступу');

INSERT INTO Promotions (promotion_name, discount_type, discount_value, category_id, supplier_id, start_date, end_date) VALUES
 ('Спекотна осінь', 'Відсоток',       20,  'Плаття',   NULL, '2026-11-01', '2026-11-30'),
 ('Zara sale!',     'Фіксована сума', 200, NULL,       3,    '2026-10-25', '2026-11-30'),
 ('Літня акція',    'Відсоток',       10,  'Штани',    NULL, '2025-05-21', '2025-06-15'),
 ('Весняні знижки', 'Фіксована сума', 100, NULL,       4,    '2025-05-13', '2025-07-23'),
 ('Супер-Акція',    'Відсоток',       50,  'Футболка', NULL, '2025-12-12', '2026-01-13'),
 ('Крута знижка',   'Відсоток',       30,  NULL,       3,    '2026-09-17', '2026-10-17'),
 ('Oysho sale',     'Фіксована сума', 300, NULL,       6,    '2025-08-29', '2025-09-30');   

INSERT INTO Positions (position_name, role_id) VALUES
 ('Власник', 1),                    -- 1
 ('Адміністратор', 2),              -- 2
 ('Заступник адміністратора', 3),   -- 3
 ('Касир', 4),                      -- 4
 ('Працівник складу', 5),           -- 5
 ('Продавець-консультант', 6),      -- 6
 ('Прибиральник', 7);               -- 7

INSERT INTO Screens (screen_id, screen_name) VALUES
 (1,  'Головна (вхід)'),
 (2,  'Головне меню'),
 (3,  'Працівники магазину'),
 (4,  'Склад'),
 (5,  'Склад проданих товарів'),
 (6,  'Постачальники'),
 (7,  'Історія чеків'),
 (8,  'Заява на повернення товару та коштів'),
 (9,  'Робочий графік працівників'),
 (10, 'Список закупівель'),
 (11, 'Статистика магазину'),
 (12, 'Створення нового користувача'),
 (13, 'Список звільнених працівників'),
 (14, 'Реєстрація нового постачальника'),
 (15, 'Пошук та редагування ціни товару / акції'),
 (16, 'Створення нової акції'),
 (17, 'Історія акцій'),
 (18, 'Деталі чека'),
 (19, 'Створення закупівлі'),
 (20, 'Деталі закупівлі'),
 (21, 'Меню касира'),
 (22, 'Пошук товару по штрихкоду'),
 (23, 'Внесення нового товару');
 
 INSERT INTO Role_screens (role_id, screen_id) VALUES
 (1,1),(2,1),(3,1),(4,1),(5,1), (1,2),(2,2),(3,2),
 (1,3),(2,3),
 (1,4),(2,4),(4,4),(5,4),
 (1,5),(2,5),(3,5),
 (1,6),(2,6),(3,6),
 (1,7),(2,7),(3,7),
 (2,8),(3,8),(4,8),
 (1,9),(2,9),(3,9),
 (1,10),(2,10),(3,10),
 (1,11),(2,11),(3,11),
 (1,12),(1,13),(1,14),(1,15),(1,16),(1,17),
 (1,18),(2,18),(3,18),
 (1,19),(2,19),               
 (1,20),(2,20),(3,20),
 (4,21),(4,22),(5,23);

 INSERT INTO Expenses (expense_date, description, amount) VALUES
 ('2026-11-01', 'Оренда приміщення',   20000.00),
 ('2026-11-01', 'Комунальні послуги',   8000.00),
 ('2026-11-01', 'Реклама',              6000.00),
 ('2026-11-01', 'Господарські витрати', 4000.00); 

INSERT INTO Workers (worker_last_name, worker_first_name, worker_middle_name, position_id, worker_phone, worker_gmail, birth_date, passport_number, worker_start_work, worker_finish_work, worker_salary) VALUES
 ('Андріїшин', 'Діана',  'Василівна',     1,'+380501110001','owner@fashion-clothes.example',   '1990-05-14','001000001','2017-07-01',NULL,        60000),
 ('Бондаренко','Олексій','Тарасович',     6,'+380987654321','oleksiy.bond@gmail.com',          '1998-03-22','001000002','2026-09-10',NULL,        27000),
 ('Ковальчук', 'Олена',  'Ігорівна',      7,'+380671234567','o.kovalchuk@nike-supply.com',     '1985-11-02','001000003','2026-09-03',NULL,        15000),
 ('Шевченко',  'Андрій', 'Володимирович', 6,'+380934567890','a.shevchenko@inditex.ua',         '1993-07-19','001000004','2020-08-13',NULL,        28000),
 ('Мельник',   'Ірина',  'Василівна',     5,'+380683216549','i.melnyk@fashion-logistics.com',  '1989-01-30','001000005','2023-07-04',NULL,        22000),
 ('Ткаченко',  'Дмитро', 'Олександрович', 2,'+380951472583','d.tkachenko@lacoste.fr',          '1987-09-09','001000006','2017-07-07',NULL,        30000),
 ('Кравченко', 'Наталія','Миколаївна',    3,'+380738529630','n.kravchenko@oyshotrade.com',     '1992-04-25','001000007','2024-11-05',NULL,        27500),
 ('Бойко',     'Сергій', 'Петрович',      4,'+380976543210','s.boyko@dutti-group.com',         '1999-12-01','001000008','2025-10-22',NULL,        21000),
 ('Лисенко',   'Марія',  'Сергіївна',     4,'+380683216549','m.lysenko@puma-distrib.com',      '2000-06-17','001000009','2025-06-30',NULL,        24000),
 ('Коваленко', 'Микита', 'Олегович',      5,'+380648264253','kovalenko.m@gmail.com',           '2001-02-08','001000010','2026-04-16',NULL,        21500),
 ('Руденко',   'Павло',  'Віталійович',   4,'+380501110011','rudenko.p@example.com',           '1996-08-12','001000011','2023-02-01','2025-05-30',19000),
 ('Гриценко',  'Олена',  'Богданівна',    7,'+380501110012','hrytsenko.o@example.com',         '1979-03-03','001000012','2024-01-15','2026-10-01',14000),
 ('Савчук',    'Роман',  'Ігорович',      6,'+380501110013','savchuk.r@example.com',           '1994-10-21','001000013','2022-03-01','2026-10-30',26000);
 
 INSERT INTO Accounts (worker_id, login, password, is_active) VALUES
 (1,  'Diana Andriishyn','owner_pass_1',  TRUE),
 (2,  'bond.oleksiy',   '1_olekciy_2',        TRUE),
 (3,  'kovalchuk.olena','password_olena',        TRUE),
 (4,  'a.shevchenko',   'shev_1234',        TRUE),
 (5,  'melnyk.iryna',   'pasw_iryna_67',        TRUE),
 (6,  'tkachenko.d',    'd_password_tk',        TRUE),
 (7,  'n.kravchenko',   '1243568709',        TRUE),
 (8,  'boyko.sergiy',   'b.s.password',        TRUE),
 (9,  'm.lysenko',      'lysenko_m_psw',        TRUE),
 (10, 'mykyta.kov',     'password_kov.',       TRUE),
 (11, 'rudenko.p',      '0192837465',       FALSE),   
 (12, 'hrytsenko.o',    'o.hryt.passwrd.',       FALSE),
 (13, 'savchuk.r',      'password_savchuk_5',       FALSE);

 INSERT INTO Purchases (created_at, supplier_id, status) VALUES
 ('2026-10-26 10:00:00', 1, 'Отримано'),     -- 1  Stradivarius
 ('2026-10-27 11:22:00', 4, 'Отримано'),     -- 2  Bershka
 ('2026-10-28 10:45:00', 8, 'Отримано'),     -- 3  Puma
 ('2026-10-29 12:00:00', 7, 'Отримано'),     -- 4  Massimo Dutti
 ('2026-10-30 16:34:00', 2, 'Отримано'),     -- 5  Nike
 ('2026-10-31 18:34:00', 5, 'Отримано'),     -- 6  Lacoste
 ('2026-11-01 12:32:00', 1, 'Отримано'),     -- 7  Stradivarius
 ('2026-11-02 16:57:00', 3, 'Очікується'),   -- 8  Zara
 ('2026-11-03 13:15:00', 6, 'Очікується');   -- 9  Oysho

 INSERT INTO Cash_register_receipt (receipt_number, sale_date, worker_id, payment_method, discount_card, status_product) VALUES
 (1,  '2026-10-22 10:05:00', 8, 'Готівка', FALSE, 'Оплачено'),
 (2,  '2026-10-22 11:20:00', 9, 'Картка',  TRUE,  'Оплачено'),
 (3,  '2026-10-22 11:45:00', 8, 'Картка',  FALSE, 'Оплачено'),
 (4,  '2026-10-22 12:10:00', 9, 'Готівка', FALSE, 'Оплачено'),
 (5,  '2026-10-22 12:30:00', 9, 'Картка',  FALSE, 'Повернено'),
 (6,  '2026-10-23 10:40:00', 8, 'Картка',  TRUE,  'Оплачено'),
 (7,  '2026-10-24 13:15:00', 9, 'Готівка', FALSE, 'Оплачено'),
 (8,  '2026-10-26 15:00:00', 8, 'Картка',  FALSE, 'Оплачено'),
 (9,  '2026-10-28 16:20:00', 9, 'Картка',  TRUE,  'Оплачено'),
 (10, '2026-11-02 10:16:00', 8, 'Готівка', FALSE, 'Оплачено'),
 (11, '2026-11-02 10:32:00', 8, 'Картка',  FALSE, 'Повернено'),
 (12, '2026-11-02 14:32:00', 8, 'Картка',  FALSE, 'Оплачено'),
 (13, '2026-11-02 15:10:00', 8, 'Готівка', FALSE, 'Оплачено'),
 (14, '2026-11-02 16:05:00', 8, 'Картка',  TRUE,  'Оплачено'),
 (15, '2026-11-02 17:40:00', 8, 'Готівка', FALSE, 'Оплачено'),
 (16, '2026-11-02 18:25:00', 8, 'Картка',  FALSE, 'Оплачено'),
 (17, '2026-11-03 10:20:00', 9, 'Картка',  FALSE, 'Оплачено'),
 (18, '2026-11-03 11:05:00', 9, 'Готівка', FALSE, 'Оплачено'),
 (19, '2026-11-03 12:30:00', 9, 'Картка',  TRUE,  'Оплачено'),
 (20, '2026-11-03 13:45:00', 9, 'Готівка', FALSE, 'Оплачено');

 INSERT INTO History_receipts
 (receipt_number_id, product_id, amount_id, price_id, new_price_id) VALUES
  (1,  2, 1,  799.00,  799.00),
  (2,  5, 1,  699.00,  594.15),
  (3,  7, 1, 1399.00, 1399.00),
  (3, 11, 1,  599.00,  599.00),
  (4, 12, 1, 1899.00, 1899.00),
  (5,  1, 1,  799.00,  799.00),     -- чек повернено
  (6, 10, 1, 1799.00, 1529.15),
  (7,  6, 2,  999.00,  999.00),
  (8, 13, 1, 1299.00, 1299.00),
  (8,  8, 1, 1299.00, 1299.00),
  (9,  4, 1, 1599.00, 1359.15),
  (10,14, 1, 1499.00, 1299.00),     -- чек № 10 
  (10,15, 1,  799.00,  500.00),
  (10,16, 1,  599.00,  400.00),
  (11, 9, 1,  999.00,  999.00),     -- чек повернено
  (12, 8, 1, 1299.00, 1250.00),
  (13, 3, 1, 2499.00, 2499.00);
INSERT INTO History_receipts
 (receipt_number_id, product_id, amount_id, price_id, new_price_id) VALUES
  (14,  4, 1, 1599.00, 1359.15),   
  (14, 16, 1,  599.00,  509.15),
  (15, 10, 1, 1799.00, 1799.00),
  (16,  5, 1,  699.00,  559.20),   
  (16, 15, 1,  799.00,  799.00),
  (17, 14, 1, 1499.00, 1299.00),   
  (17,  9, 1,  999.00,  999.00),
  (18,  2, 1,  799.00,  799.00),
  (19,  7, 1, 1399.00, 1189.15),   
  (19,  8, 1, 1299.00, 1104.15),
  (20,  6, 1,  999.00,  999.00),
  (20,  1, 2,  799.00,  799.00);

 INSERT INTO Purchase_items (purchase_id, barcode_id, category, brand_name_id, human, color, size, quantity, price_id) VALUES
 (1, '1478394726483', 'Спідниця', 'Stradivarius',  'Жіночий',   'Голубий',    'XXS',  50,  710.00),   -- 35 500,00
 (2, '8649372947362', 'Плаття',   'Bershka',       'Жіночий',   'Червоний',   'XS',  100,  430.00),   -- 43 000,00
 (3, '5900000000013', 'Футболка', 'Puma',          'Чоловічий', 'Чорний',     'M',   100,  550.00),   -- 55 000,00
 (4, '2163926490472', 'Сорочка',  'Massimo Dutti', 'Жіночий',   'Білий',      'XL',   80,  650.00),   -- 52 000,00
 (5, '2057830282225', 'Футболка', 'Nike',          'Жіночий',   'Розовий',    'S',   100,  650.00),   -- 65 000,00
 (6, '2615493293404', 'Кофта',    'Lacoste',       'Жіночий',   'Жовтий',     'L',    10, 1500.00),   -- 22 648,00
 (6, '3600000000019', 'Футболка', 'Lacoste',       'Чоловічий', 'Білий',      'M',     8,  956.00),
 (7, '9262745274932', 'Куртка',   'Stradivarius',  'Чоловічий', 'Чорний',     'M',    50,  600.00),   -- 30 000,00
 (8, '4638746387238', 'Штани',    'Zara',          'Жіночий',   'Чорний',     'L',     8,  799.00),   -- 67 000,00
 (8, '6583729038372', 'Піджак',   'Zara',          'Чоловічий', 'Коричневий', 'L',   100,  606.08),
 (9, '6749274927648', 'Светр',    'Oysho',         'Чоловічий', 'Зелений',    'XS',   80,  700.00);   -- 56 000,00

 INSERT INTO Store_hours (weekday, open_time, close_time) VALUES
 (1,'10:00','19:00'), (2,'10:00','19:00'), (3,'10:00','19:00'), (4,'10:00','19:00'),(5,'10:00','19:00'), (6,'10:00','17:00'), (7,'10:00','17:00');

INSERT INTO Product_return
 (receipt_number_id, last_name, first_name, middle_name, address, birthday, number_passport, phone,
  description_return, admin_name, cost, cost_date, return_date, payment, number_card) VALUES
 (5,  'Шевченко', 'Оксана', 'Іванівна',  'вул. Леонтовича 67, 11',         '1999-12-12', '003489215', '+380123456789',
  'Повертаю назад ці штани, тому що не підійшов розмір.', 'Андріїшин Діана Василівна', 799.00, '2026-10-22 12:30:00', '2026-10-27 12:00:00', 'Картка', '3529263894835654990'),
 (11, 'Іваненко', 'Марія',  'Петрівна',  'м. Коломия, вул. Франка 15, 3',  '1995-04-18', '001234567', '+380631234567',
  'Дефект застібки', 'Андріїшин Діана Василівна', 999.00, '2026-11-02 10:32:00', '2026-11-02 11:10:00', 'Картка', '4000123412341234');

INSERT INTO Work_shifts (worker_id, shift_date, start_time, end_time) VALUES
 (2, '2026-11-02', '10:00', '18:00'),
 (2, '2026-11-03', '10:00', '19:00'),
 (2, '2026-11-05', '10:00', '18:00'),
 (2, '2026-11-06', '10:00', '19:00'),
 (2, '2026-11-08', '10:00', '17:00'),
 (3, '2026-11-02', '17:00', '19:00'),
 (3, '2026-11-03', '17:00', '19:00'),
 (3, '2026-11-04', '17:00', '19:00'),
 (3, '2026-11-06', '17:00', '19:00'),
 (3, '2026-11-07', '15:00', '17:00'),
 (4, '2026-11-02', '10:00', '19:00'),
 (4, '2026-11-04', '10:00', '18:00'),
 (4, '2026-11-05', '10:00', '19:00'),
 (4, '2026-11-07', '10:00', '17:00'),
 (4, '2026-11-08', '10:00', '17:00'),
 (5, '2026-11-02', '10:00', '13:00'),
 (5, '2026-11-03', '10:00', '13:00'),
 (5, '2026-11-05', '10:00', '13:00'),
 (5, '2026-11-06', '10:00', '13:00'),
 (6, '2026-11-02', '12:00', '19:00'),
 (6, '2026-11-03', '12:00', '19:00'),
 (6, '2026-11-05', '12:00', '19:00'),
 (6, '2026-11-06', '12:00', '19:00'),
 (6, '2026-11-08', '12:00', '17:00'),
 (7, '2026-11-03', '10:00', '12:00'),
 (7, '2026-11-04', '12:00', '19:00'),
 (7, '2026-11-06', '10:00', '12:00'),
 (7, '2026-11-07', '12:00', '17:00'),
 (8, '2026-11-02', '10:00', '19:00'),
 (8, '2026-11-04', '10:00', '19:00'),
 (8, '2026-11-06', '10:00', '19:00'),
 (8, '2026-11-08', '10:00', '17:00'),
 (9, '2026-11-03', '10:00', '19:00'),
 (9, '2026-11-05', '10:00', '19:00'),
 (9, '2026-11-07', '10:00', '17:00');
 
 /*
 -- ДОСТУПНІ ЕКРАНИ ДЛЯ ПЕВНОГО ПРАЦІВНИКА -----------------------------------------------
SELECT 
    s.screen_id AS 'Код',
    s.screen_name AS 'Екран'
FROM role_screens AS rs
JOIN screens AS s 
    ON s.screen_id = rs.screen_id
WHERE rs.role_id = (SELECT p.role_id
                    FROM workers AS w
                    JOIN positions AS p ON p.position_id = w.position_id
                    WHERE w.worker_id = 1)
ORDER BY s.screen_id;
*/
    /*
    -- МЕНЮШКА КАСИРА ------------------------------------------------------------------------------------------
    SELECT
    cr.number as "№",
    cr.barcode_id as "Штрихкод",
    ss.category as "Категорія",
    cr.brand_name_id as "Бренд",
    ss.human as "Стать",
    ss.color as "Колір",
    ss.size as "Розмір",
    cr.amount_id as "Кількість",
    ss.price as "Ціна",
    ROUND(ss.price * (1 - cr.discount / 100), 2) AS "Сума",
    ss.status
FROM Cash_register cr
LEFT JOIN Shop_storage ss
    ON cr.barcode_id = ss.barcode;
    */

    /*
    -- РОЗРАХУНКОВІ ДАНІ В МЕНЮШЦІ КАСИРА
    SELECT 
    SUM(COALESCE(cr.amount_id, 1)) AS "Загальна кількість позицій",
    CONCAT('-', COALESCE(MAX(cr.discount), 0), '%') AS "Відсоток знижки",
    ROUND(
        SUM(ss.price * COALESCE(cr.amount_id, 1) * (COALESCE(cr.discount, 0) / 100.0)),
        2
    ) AS "Знижка",
    MAX(cr.card) AS "Карта на знижку",
    MAX(cr.discount_existence) AS "Знижка",
    SUM(COALESCE(ROUND(ss.price * (1 - cr.discount / 100), 2),0.00)) AS "РАЗОМ: "
FROM Cash_register cr
LEFT JOIN Shop_storage ss
    ON cr.barcode_id = ss.barcode;
    */

	/*
    -- ЧЕК З меню-----------------------------------------------------------------------------------------------
    SELECT
    cr.number AS "№",
    now() AS "Дата купівлі",
    cr.barcode_id AS "Штрихкод",
    ss.category AS "Категорія",
    cr.brand_name_id AS "Бренд",
    ss.human AS "Стать",
    ss.size AS "Розмір",
    ss.price AS "Ціна",
    CONCAT('-', COALESCE(MAX(cr.discount), 0), '%') AS "Знижка",
    ROUND(ss.price * (1 - cr.discount / 100), 2) AS "Сума",
    cr.amount_id AS "Кількість",
    SUM(cr.amount_id) OVER () AS "Загальна кількість позицій",

    COALESCE(
        (
            SELECT payment_method
            FROM Cash_register_receipt 
            LIMIT 1
        ),
        'Картка'
        ) AS "Спосіб оплати",

    SUM(ROUND(
            COALESCE(cr.new_price, ss.price * (1 - COALESCE(cr.discount, 0) / 100), 0.00) * COALESCE(cr.amount_id, 1),2)
        ) OVER () AS "РАЗОМ:",

    CASE WHEN cr.card = 'Присутня' THEN "Присутня" ELSE "Немає" END AS "Картка на знижку",
        (
            SELECT CONCAT_WS(' ', w.worker_first_name, w.worker_middle_name)
            FROM Workers AS w
            WHERE w.worker_id = 8 
        )AS "Касир"

FROM Cash_register AS cr
LEFT JOIN Shop_storage ss
    ON cr.barcode_id = ss.barcode
GROUP BY cr.number;
*/

/*SELECT
    r.receipt_number,
    r.sale_date,
    r.total_cost_id,
    'Оплачено',
    r.worker_id,
    COALESCE(r.payment_method, 'Готівка'),
    COALESCE(s.product_id, c.number),
    c.barcode_id,
    c.category_id,
    c.brand_name_id,
    c.human_id,
    c.size_id,
    GREATEST(COALESCE(c.amount_id, r.total_amount_id, 1), 1),
    COALESCE(c.price_id, s.price, r.total_cost_id),
    COALESCE(c.new_price, c.price_id, s.price, r.total_cost_id)
FROM Cash_register_receipt AS r
JOIN Cash_register AS c
    ON c.barcode_id IS NOT NULL
LEFT JOIN Shop_storage AS s
    ON s.barcode = c.barcode_id
WHERE r.receipt_number = 1;


-- СКЛАД  ( БЕЗ ПРОДАНИХ ТОВАРІВ )-----------------------------------------------------------------------
SELECT                                                                     
    product_id AS "№" ,        
    barcode AS "Штрихкод" ,
    category AS "Категорія",
    brand_name AS "Бренд",
    human AS "Стать",
    color AS "Колір",
    size AS "Розмір",
    amount AS "Кількість",
    price AS "Ціна",                                              
    status AS "Статус"
FROM Shop_storage WHERE status not like "Продано";
*/

/*
-- ФІЛЬТРАЦІЯ ПРОДАНИХ
SELECT
    product_id AS "№" ,        
    barcode AS "Штрихкод" ,
    category AS "Категорія",
    brand_name AS "Бренд",
    human AS "Стать",
    color AS "Колір",
    size AS "Розмір",
    amount AS "Кількість",
    price AS "Ціна",                                              
    status AS "Статус"
FROM Shop_storage WHERE
        brand_name like "Zara" AND price BETWEEN 1000 AND 2000;
*/

/*
-- СКЛАД ПРОДАНИХ ТОВАРІВ
SELECT                                                                     
    product_id AS "№" ,        
    barcode AS "Штрихкод" ,
    category AS "Категорія",
    brand_name AS "Бренд",
    human AS "Стать",
    color AS "Колір",
    size AS "Розмір",
    amount AS "Кількість",
    price AS "Ціна",                                              
    status AS "Статус"
FROM Shop_storage WHERE status like "Продано";
*/
/*
-- РОБОЧИЙ ГРАФІК  ----------------------------------------------------------------------------------------- 
SELECT
    CASE sh.weekday
        WHEN 1 THEN 'ПОНЕДІЛОК'
        WHEN 2 THEN 'ВІВТОРОК'
        WHEN 3 THEN 'СЕРЕДА'
        WHEN 4 THEN 'ЧЕТВЕР'
        WHEN 5 THEN 'П’ЯТНИЦЯ'
        WHEN 6 THEN 'СУБОТА'
        WHEN 7 THEN 'НЕДІЛЯ'
        ELSE 'НЕВІДОМИЙ ДЕНЬ'
    END AS "День",
    CONCAT(TIME_FORMAT(sh.open_time, '%H:%i'), ' - ', TIME_FORMAT(sh.close_time, '%H:%i')) AS "Години"
FROM Store_hours AS sh
ORDER BY sh.weekday;
*/
/*
-- ІСТОРІЯ ЧЕКІВ-------------------------------------------------------------------------------------------
SELECT                                                                    
    LPAD(cr.number, 5, '0') AS "№",     
    now() AS "Дата купівлі",
    SUM(ROUND(
            COALESCE(cr.new_price, ss.price * (1 - COALESCE(cr.discount, 0) / 100), 0.00) * COALESCE(cr.amount_id, 1),2)
        ) OVER () AS "РАЗОМ:",
    ss.status AS "Статус"
FROM Cash_register AS cr
LEFT JOIN Shop_storage ss
   ON cr.barcode_id = ss.barcode
GROUP BY cr.number;

-- КНОПКА "ПЕРЕГЛЯНУТИ"
SELECT 
    LPAD(cr.number, 5, '0') AS "№",
    (
    SELECT CASE
             WHEN MAX(h.status_product = 'Повернено') = 1 THEN 'Повернено'
             ELSE 'Оплачено'
           END
    FROM History_receipts AS h
    WHERE h.receipt_number_id = cr.number
    ) AS "Статус",
    (
        SELECT CONCAT_WS(' ', w.worker_first_name, worker_last_name, w.worker_middle_name)
        FROM Workers AS w
        WHERE w.worker_id = 8 
    )AS "Касир",
    COALESCE((
            SELECT payment_method
            FROM Cash_register_receipt 
            LIMIT 1
        ), 'Картка' ) AS "Спосіб оплати",                                                               
        cr.number AS "№",        
        cr.barcode_id AS "Штрихкод",
        ss.category AS "Категорія",
        cr.brand_name_id AS "Бренд",
        ss.human AS "Стать",
        ss.size AS "Розмір",
        ss.price AS "Ціна",
        ROUND(ss.price * (1 - cr.discount / 100), 2) AS "Сума",
    CONCAT( SUM( ROUND(
            COALESCE(cr.new_price, ss.price * (1 - COALESCE(cr.discount, 0) / 100), 0.00)
            * COALESCE(cr.amount_id, 1), 2 )) OVER (), 'грн.'
    ) AS "РАЗОМ:"
FROM Cash_register AS cr
LEFT JOIN Shop_storage ss
   ON cr.barcode_id = ss.barcode
GROUP BY cr.number;
*/

-- написати селект історії чеку де відбулось повернення а не Оплачено

/*
-- СПИСОК ЗАКУПІВЕЛЬ-----------------------------------------------------------------------------------------
SELECT
    p.purchase_id AS "№",
    DATE_FORMAT(p.created_at, '%d.%m.%Y %H:%i:%s') AS "Дата",
    CONCAT_WS(' ', s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name) AS "Постачальник",
    p.status AS "Статус"
FROM Purchases p
JOIN Suppliers AS s 
    ON s.number = p.supplier_id
ORDER BY p.purchase_id DESC;

-- ДЕТАЛІ ЗАКУПІВЛІ
SELECT
    pi.category AS "Категорія",
    pi.barcode_id AS "Штрихкод",
    pi.brand_name_id AS "Бренд",
    pi.human AS "Стать",
    pi.color AS "Колір",
    pi.size AS "Розмір",
    pi.quantity AS "Кількість",
    CONCAT(pi.price_id, ' грн.') AS "Ціна за одиницю",
    CONCAT(pi.line_total, ' грн.')AS "ЗАГАЛЬНА ЦІНА: ",
    CONCAT_WS(' ', s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name) AS "Постачальник"
FROM Purchase_items AS pi
JOIN Purchases AS p 
    ON pi.purchase_id = p.purchase_id
JOIN Suppliers AS s
    ON s.number = p.supplier_id
-- WHERE pi.barcode_id = '4638746387238'; ЯК НА ЕКРАНІ
WHERE pi.barcode_id = '1478394726483';  -- ДЕТАЛІ НОВОЇ ЗАКУПІВЛІ
*/

/*
-- СТВОРИТИ НОВУ ЗАКУПІВЛЮ
INSERT INTO Purchases (supplier_id, created_at, status)
VALUES (1, NOW(), 'Очікується');
INSERT INTO Purchase_items (
    purchase_id,
    category,
    barcode_id,
    brand_name_id,
    human,
    color,
    size,
    quantity,
    price_id
)
VALUES (
    10, 'Спідниця', '1478394726483', 'Stradivarius', 'Жіночий','Голубий', 'XXS', 50, 999.0
);
-- ДЕТАЛІ НОВОЇ ЗАКУПІВЛІ
SELECT
    pi.category AS "Категорія",
    pi.barcode_id AS "Штрихкод",
    pi.brand_name_id AS "Бренд",
    pi.human AS "Стать",
    pi.color AS "Колір",
    pi.size AS "Розмір",
    pi.quantity AS "Кількість",
    CONCAT(pi.price_id, ' грн.') AS "Ціна за одиницю",
    CONCAT(pi.line_total, ' грн.')AS "ЗАГАЛЬНА ЦІНА: ",
    CONCAT_WS(' ', s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name) AS "Постачальник"
FROM Purchase_items AS pi
JOIN Purchases AS p 
    ON p.purchase_id = pi.purchase_id
JOIN Suppliers AS s 
    ON s.number = p.supplier_id
WHERE p.purchase_id = 10; 
*/
/*
-- ПРАЦІВНИКИ МАГАЗИНУ (ДЛЯ ВЛАСНИКА)---------------------------------------------------------------------------
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "ПІБ",
    p.position_name AS "Посада",
    a.login AS "Логін",
    w.worker_phone AS "Номер телефону",
    w.worker_gmail AS "Електронна пошта",
    DATE_FORMAT(w.worker_start_work, '%d.%m.%Y') AS "Дата прийняття на роботу",
    w.worker_salary AS "Зарплата"
FROM Workers w
LEFT JOIN Positions AS p
    ON w.position_id = p.position_id
JOIN Accounts AS a
    ON w.worker_id = a.worker_id;

-- ЗВІЛЬНЕНІ ПРАЦІВНИКИ МАГАЗИНУ (ДЛЯ ВЛАСНИКА)
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "ПІБ",
    p.position_name AS "Посада",
    a.login AS "Логін",
    w.worker_phone AS "Номер телефону",
    w.worker_gmail AS "Електронна пошта",
    DATE_FORMAT(w.worker_start_work, '%d.%m.%Y') AS "Дата прийняття на роботу",
    w.worker_salary AS "Зарплата"
FROM Workers w
LEFT JOIN Positions AS p
ON w.position_id = p.position_id
JOIN Accounts AS a
ON w.worker_id = a.worker_id
WHERE a.is_active IS FALSE;
*/


-- ПРАЦІВНИКИ МАГАЗИНУ (ДЛЯ АДМІНІСТРАТОРА/ЗАСТУПНИКА)
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "ПІБ",
    p.position_name AS "Посада",
    a.login AS "Логін",
    w.worker_phone AS "Номер телефону",
    w.worker_gmail AS "Електронна пошта",
    DATE_FORMAT(w.worker_start_work, '%d.%m.%Y') AS "Дата прийняття на роботу",
    w.worker_salary AS "Зарплата"
FROM Workers w
LEFT JOIN Positions AS p
    ON w.position_id = p.position_id
JOIN Accounts AS a
    ON w.worker_id = a.worker_id
WHERE p.position_name NOT LIKE 'Адміністратор' 
AND p.position_name NOT LIKE "Заступник адміністратора"
AND p.position_name NOT LIKE "Власник"
ORDER BY w.worker_id;


/*
-- ПОШУК ТА РЕДГУВАННЯ ЦІНИ ТОВАРУ------------------------------------------------------------------------------
-- пошук за штрихкодом
SELECT 
    ss.category AS "Назва товару", 
    ss.brand_name AS "Бренд", 
    ss.color AS "Колір", 
    ss.size AS "Розмір",
    ss.price AS "ЦІНА", 
    ss.cost_price AS "ЗАКУПІВЕЛЬНА ЦІНА"
FROM Shop_storage AS ss
WHERE ss.barcode ='2163926490472';
-- збереження нової ціни

UPDATE Shop_storage AS ss
SET price = 749.00
WHERE barcode = '2163926490472';
 -- вивід товару уже з новою ціною
SELECT 
    ss.category AS "Назва товару", 
    ss.brand_name AS "Бренд", 
    ss.color AS "Колір", 
    ss.size AS "Розмір",
    ss.price AS "ЦІНА", 
    ss.cost_price AS "ЗАКУПІВЕЛЬНА ЦІНА"
FROM Shop_storage AS ss
WHERE ss.barcode ='2163926490472';
*/

/*
-- ВСІ АКЦІЇ------------------------------------------------------------------------------------------------
SELECT
    promotion_name AS "Назва акції",
    discount_type AS "Тип",

    CASE 
        WHEN discount_type LIKE "Відсоток" THEN CONCAT('-', discount_value, '%')
        WHEN discount_type LIKE "Фіксована сума" THEN CONCAT('-', discount_value, ' грн.')
    ELSE 'Не вказано'
    END AS "Значення",

    CASE 
        WHEN category_id IS NOT NULL THEN category_id
        WHEN supplier_id IS NOT NULL THEN brand_name
    ELSE 'Не вказано'
    END AS "Категорія/товар",

    DATE_FORMAT(start_date, '%d.%m.%Y') AS "Період дії (початок)",
    DATE_FORMAT(end_date, '%d.%m.%Y') AS "Період дії (кінець)",

    CASE
        WHEN start_date <= '2026-11-30' AND end_date >= '2026-11-01' THEN 'Активний'
        ELSE 'Не активний'
    END AS "Статус"
FROM Promotions
LEFT JOIN Suppliers AS s
    ON supplier_id = s.number;

-- ТІЛЬКИ АКТИВНІ АКЦІЇ
SELECT
    promotion_name AS "Назва акції",
    discount_type AS "Тип",

    CASE 
        WHEN discount_type LIKE "Відсоток" THEN CONCAT('-', discount_value, '%')
        WHEN discount_type LIKE "Фіксована сума" THEN CONCAT('-', discount_value, ' грн.')
    ELSE 'Не вказано'
    END AS "Значення",

    CASE 
        WHEN category_id IS NOT NULL THEN category_id
        WHEN supplier_id IS NOT NULL THEN brand_name
    ELSE 'Не вказано'
    END AS "Категорія/товар",

    DATE_FORMAT(start_date, '%d.%m.%Y') AS "Період дії (початок)",
    DATE_FORMAT(end_date, '%d.%m.%Y') AS "Період дії (кінець)",
    'Активний' AS "Статус"
FROM Promotions
LEFT JOIN Suppliers AS s
    ON supplier_id = s.number
WHERE start_date <= '2026-11-30'AND end_date >= '2026-11-01';
*/

-- РОБОЧИЙ ГРАФІК ПРАЦІВНИКІВ------------------------------------------------------------------------------------
/*
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "Працівник",
    p.position_name AS "Посада",
    COALESCE(MAX(CASE WHEN ws.shift_date = '2026-11-02'
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Пн 02.11.2026",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD('2026-11-02', INTERVAL 1 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Вт 03.11.2026",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD('2026-11-02', INTERVAL 2 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Ср 04.11.2026",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD('2026-11-02', INTERVAL 3 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Чт 05.11.2026",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD('2026-11-02', INTERVAL 4 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Пт 06.11.2026",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD('2026-11-02', INTERVAL 5 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Сб 07.11.2026",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD('2026-11-02', INTERVAL 6 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Нд 08.11.2026"
FROM Workers w
LEFT JOIN Positions p
    ON p.position_id = w.position_id
LEFT JOIN Work_shifts ws
    ON ws.worker_id = w.worker_id
   AND ws.shift_date BETWEEN '2026-11-02' AND DATE_ADD('2026-11-02', INTERVAL 6 DAY)
WHERE w.worker_finish_work IS NULL
  AND p.position_name not like 'Власник'
  AND (NULL IS NULL OR p.position_name = NULL)
  AND (NULL IS NULL OR CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) LIKE CONCAT('%', NULL, '%'))
GROUP BY w.worker_id, w.worker_last_name, w.worker_first_name, w.worker_middle_name, p.position_name
ORDER BY w.worker_id;

-- Скільки змін і годин відпрацював кожен за місяць (потрібно і для статистики)
SELECT CONCAT_WS(' ', w.worker_last_name, w.worker_first_name) AS "Працівник",
       COUNT(*) AS "Змін",
       ROUND(SUM(TIME_TO_SEC(TIMEDIFF(ws.end_time, ws.start_time))) / 3600, 1) AS "Годин"
FROM Work_shifts AS ws
JOIN Workers AS w ON w.worker_id = ws.worker_id
WHERE MONTH(ws.shift_date) = 11 AND YEAR(ws.shift_date) = 2026
GROUP BY w.worker_id, w.worker_last_name, w.worker_first_name
ORDER BY COUNT(*) DESC;
*/
/*
-- ПОШУК ТОВАРУ ПО ШТРИХКОДУ---------------------------------------------------------------------------------------------
SELECT 
    ss.product_id AS "№" ,        
    ss.barcode AS "Штрихкод" ,
    ss.category AS "Категорія",
    ss.brand_name AS "Бренд",
    ss.human AS "Стать",
    ss.color AS "Колір",
    ss.size AS "Розмір",
    ss.amount AS "Кількість",
    ss.price AS "Ціна",    
    ROUND(ss.price * (1 - 15 / 100), 2) AS "Сума",                              
    ss.status AS "Статус"
FROM Shop_storage AS ss
LEFT JOIN Cash_register AS cr
    ON ss.barcode = cr.barcode_id
WHERE ss.barcode = '8649372947362';
*/

-- СТАТИСТИКА МАГАЗИНУ -------------------------------------------------------------------------------------------------------------------
/*
SELECT
    COALESCE((
        SELECT SUM(total_cost_id)
        FROM Cash_register_receipt
        WHERE status_product = 'Оплачено' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11), 0) AS "Загальний виторг",
    COALESCE((
        SELECT COUNT(*)
        FROM Cash_register_receipt
        WHERE status_product = 'Оплачено' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11), 0) AS "Кількість чеків",
    COALESCE((
        SELECT ROUND(AVG(total_cost_id), 2)
        FROM Cash_register_receipt
        WHERE status_product = 'Оплачено' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11 ), 0) AS "Середній чек",
    COALESCE((
        SELECT SUM(amount_id)
        FROM History_receipts
        WHERE status_product = 'Оплачено' AND YEAR(sale_date_id) = 2026 AND MONTH(sale_date_id) = 11 ), 0) AS "Продано одиниць",


    COALESCE((
        SELECT COUNT(*)
        FROM Product_return
        WHERE YEAR(return_date) = 2026 AND MONTH(return_date) = 11 ), 0) AS "Повернень",
    COALESCE((
        SELECT SUM(amount)
        FROM Expenses
        WHERE YEAR(expense_date) = 2026 AND MONTH(expense_date) = 11 ), 0) AS "Витрати",

    COALESCE((
        SELECT SUM(hr.amount_id * ss.cost_price)
        FROM History_receipts hr
        JOIN Shop_storage ss ON ss.barcode = hr.barcode_id
        WHERE hr.status_product = 'Оплачено' AND YEAR(hr.sale_date_id) = 2026 AND MONTH(hr.sale_date_id) = 11 ), 0) AS "Собівартість проданого",

    ROUND(
        COALESCE((
            SELECT SUM(total_cost_id)
            FROM Cash_register_receipt
            WHERE status_product = 'Оплачено' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11 ), 0)
        -
        COALESCE((
            SELECT SUM(hr.amount_id * ss.cost_price)
            FROM History_receipts hr
            JOIN Shop_storage ss ON ss.barcode = hr.barcode_id
            WHERE hr.status_product = 'Оплачено' AND YEAR(hr.sale_date_id) = 2026 AND MONTH(hr.sale_date_id) = 11 ), 0), 2) AS "Валовий прибуток",

    ROUND(
        (COALESCE((
                SELECT SUM(total_cost_id)
                FROM Cash_register_receipt
                WHERE status_product = 'Оплачено' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11 ), 0)
            -
            COALESCE((
                SELECT SUM(hr.amount_id * ss.cost_price)
                FROM History_receipts hr
                JOIN Shop_storage ss ON ss.barcode = hr.barcode_id
                WHERE hr.status_product = 'Оплачено' AND YEAR(hr.sale_date_id) = 2026 AND MONTH(hr.sale_date_id) = 11 ), 0))
        -
        COALESCE((
            SELECT SUM(amount)
            FROM Expenses
            WHERE YEAR(expense_date) = 2026 AND MONTH(expense_date) = 11 ), 0), 2) AS "Чистий прибуток",


    COALESCE((SELECT SUM(amount) FROM Shop_storage), 0) AS "Усього товарних позицій",

    COALESCE((SELECT SUM(amount) FROM Shop_storage WHERE amount > 0 AND status NOT LIKE 'Продано'), 0) AS "Товарів у наявності",

    COALESCE((SELECT COUNT(*) FROM Shop_storage WHERE amount = 0 OR status = 'Продано'), 0) AS "Товарів немає в наявності",

    COALESCE((
        SELECT MAX(total_cost_id)
        FROM Cash_register_receipt
        WHERE status_product = 'Оплачено' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11 ), 0) AS "Найбільший чек",

    COALESCE((
        SELECT COUNT(*)
        FROM Workers
        WHERE worker_finish_work IS NULL ), 0) AS "Усього працівників",

    COALESCE((
        SELECT COUNT(*)
        FROM Work_shifts
        WHERE YEAR(shift_date) = 2026 AND MONTH(shift_date) = 11), 0) AS "Загальна кількість змін за місяць",

    COALESCE((
        SELECT COUNT(*)
        FROM Cash_register_receipt
        WHERE status_product = 'Оплачено' AND payment_method = 'Готівка' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11 ), 0) AS "Усього оплат готівкою",

    COALESCE((
        SELECT COUNT(*)
        FROM Cash_register_receipt
        WHERE status_product = 'Оплачено'AND payment_method = 'Картка' AND YEAR(sale_date) = 2026 AND MONTH(sale_date) = 11), 0) AS "Усього оплат карткою";
*/





