 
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


SELECT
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


-- написати селект історії чеку де відбулось повернення а не Оплачено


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


-- СТАТИСТИКА МАГАЗИНУ -------------------------------------------------------------------------------------------------------------------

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
