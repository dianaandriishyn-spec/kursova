USE new_shop;

-- Е3 «Працівники магазину» 
-- Q3.1 
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "ПІБ",
    p.position_name AS "Посада",
    a.login AS "Логін",
    w.worker_phone AS "Номер телефону",
    w.worker_gmail AS "Електронна пошта",
    DATE_FORMAT(w.worker_start_work, '%d.%m.%Y') AS "Дата прийняття на роботу",
    w.worker_salary AS "Зарплата"
FROM Workers AS w
LEFT JOIN Positions AS p ON w.position_id = p.position_id
JOIN Accounts AS a       ON w.worker_id  = a.worker_id
ORDER BY w.worker_id;

-- Q3.2 
SET @position := NULL, @salary_from := 20000, @salary_to := 30000;
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "ПІБ",
    p.position_name AS "Посада",
    w.worker_salary AS "Зарплата",
    ROUND(AVG(w.worker_salary) OVER (PARTITION BY w.position_id), 2) AS "Середня по посаді",
    w.worker_salary - ROUND(AVG(w.worker_salary) OVER (PARTITION BY w.position_id), 2) AS "Відхилення від середньої",
    RANK() OVER (ORDER BY w.worker_salary DESC) AS "Місце за зарплатою"
FROM Workers AS w
JOIN Positions AS p ON p.position_id = w.position_id
WHERE w.worker_finish_work IS NULL
  AND (@position IS NULL OR p.position_name = @position)
  AND w.worker_salary BETWEEN @salary_from AND @salary_to
ORDER BY w.worker_salary DESC;

-- Е4 «Склад» 
-- Q4.1 
SELECT product_id AS "№", barcode AS "Штрихкод", category AS "Категорія", brand_name AS "Бренд",
       human AS "Стать", color AS "Колір", size AS "Розмір", amount AS "Кількість",
       price AS "Ціна", status AS "Статус"
FROM Shop_storage
WHERE status NOT LIKE 'Продано'
ORDER BY product_id;

-- Q4.2 
SET @brand := 'Zara', @price_from := 1000, @price_to := 2000;
SELECT product_id AS "№", barcode AS "Штрихкод", category AS "Категорія", brand_name AS "Бренд",
       human AS "Стать", color AS "Колір", size AS "Розмір", amount AS "Кількість",
       price AS "Ціна", status AS "Статус"
FROM Shop_storage
WHERE brand_name LIKE @brand AND price BETWEEN @price_from AND @price_to;

-- Q4.3 
SELECT product_id AS "№", barcode AS "Штрихкод", category AS "Категорія", brand_name AS "Бренд",
       human AS "Стать", color AS "Колір", size AS "Розмір", amount AS "Кількість",
       price AS "Ціна", status AS "Статус"
FROM Shop_storage
WHERE status NOT LIKE 'Продано' AND category LIKE '%Курт%';

-- Q4.4 
SELECT product_id AS "№", barcode AS "Штрихкод", category AS "Категорія", brand_name AS "Бренд",
       size AS "Розмір", amount AS "Кількість", price AS "Ціна", status AS "Статус"
FROM Shop_storage
WHERE status <> 'Продано' AND size IN ('S', 'M', 'L')
ORDER BY size, product_id;

-- Е6 «Постачальники» 
-- Q6.1 
SELECT
    number AS "№",
    CONCAT(supplier_last_name, ' ', supplier_first_name, ' ', supplier_middle_name) AS "ПІБ",
    brand_name AS "Назва компанії",
    supplier_phone AS "Номер телефону",
    supplier_gmail AS "Ел. пошта",
    country AS "Країна походження",
    DATE_FORMAT(supplier_start_work, '%d.%m.%Y') AS "Дата укладення договору",
    supplier_salary AS "Зарплата"
FROM Suppliers
ORDER BY number;

-- Q6.2 
SELECT
    s.number AS "№",
    CONCAT(s.supplier_last_name, ' ', s.supplier_first_name, ' ', s.supplier_middle_name) AS "ПІБ",
    s.brand_name AS "Назва компанії",
    s.country AS "Країна походження",
    s.supplier_salary AS "Зарплата"
FROM Suppliers AS s
WHERE s.supplier_salary BETWEEN 18000 AND 20000
ORDER BY s.supplier_salary DESC, s.number;

-- Q6.3 
SELECT CONCAT(supplier_last_name, ' ', supplier_first_name, ' ', supplier_middle_name) AS "ПІБ",
       country AS "Країна походження",
       DATE_FORMAT(supplier_start_work, '%d.%m.%Y') AS "Дата укладення договору"
FROM Suppliers
WHERE brand_name = 'Puma';

-- Е7 «Історія чеків» 
-- Q7.1 
SELECT
    LPAD(r.receipt_number, 7, '0') AS "Номер чека",
    DATE_FORMAT(r.sale_date, '%d.%m.%Y %H:%i') AS "Дата й час",
    CONCAT(ROUND(SUM(h.amount_id * h.new_price_id), 2), ' грн.') AS "Сума чека",
    UPPER(r.status_product) AS "Статус"
FROM Cash_register_receipt AS r
JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
GROUP BY r.receipt_number, r.sale_date, r.status_product
ORDER BY r.receipt_number DESC;

-- Q7.2 
SET @receipt_number := 12;
SELECT
    LPAD(r.receipt_number, 7, '0') AS "Номер чека",
    DATE_FORMAT(r.sale_date, '%d.%m.%Y %H:%i') AS "Дата й час",
    ROUND(SUM(h.amount_id * h.new_price_id), 2) AS "Сума чека",
    UPPER(r.status_product) AS "Статус"
FROM Cash_register_receipt AS r
JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
WHERE r.receipt_number = @receipt_number
GROUP BY r.receipt_number, r.sale_date, r.status_product;

-- Q7.3 
SET @date_from := '2026-11-02', @date_to := '2026-11-02';
SELECT
    LPAD(r.receipt_number, 7, '0') AS "Номер чека",
    DATE_FORMAT(r.sale_date, '%d.%m.%Y %H:%i') AS "Дата й час",
    ROUND(SUM(h.amount_id * h.new_price_id), 2) AS "Сума чека",
    UPPER(r.status_product) AS "Статус"
FROM Cash_register_receipt AS r
JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
WHERE r.sale_date >= @date_from AND r.sale_date < DATE_ADD(@date_to, INTERVAL 1 DAY)
GROUP BY r.receipt_number, r.sale_date, r.status_product
ORDER BY r.receipt_number DESC;

-- Q7.4 
SELECT
    LPAD(h.receipt_number_id, 7, '0') AS "Номер чека",
    SUM(h.amount_id) AS "Одиниць",
    ROUND(SUM(h.amount_id * h.new_price_id), 2) AS "Сума чека"
FROM History_receipts AS h
GROUP BY h.receipt_number_id
HAVING SUM(h.amount_id * h.new_price_id) >= 1500
ORDER BY h.receipt_number_id;

-- Q7.5 
SELECT h.barcode_id AS "Штрихкод", s.category AS "Товар", h.brand_name_id AS "Бренд",
       h.amount_id AS "Кількість", h.price_id AS "Ціна без знижки", h.new_price_id AS "Ціна зі знижкою",
       ROUND(h.amount_id * h.new_price_id, 2) AS "Сума",
       CONCAT_WS(' ', w.worker_last_name, w.worker_first_name) AS "Касир",
       h.payment_method_id AS "Оплата"
FROM History_receipts AS h
JOIN Shop_storage AS s ON s.product_id = h.product_id
LEFT JOIN Workers AS w ON w.worker_id = h.worker_id
WHERE h.receipt_number_id = 10;

-- Е8 «Заява на повернення» 
-- Q8.1 
SET @receipt_number := 5;
SELECT DATE_FORMAT(r.sale_date, '%d.%m.%Y') AS "Дата купівлі товару",
       r.payment_method AS "Тип оплати",
       ROUND(SUM(h.amount_id * h.new_price_id), 2) AS "Сума коштів",
       r.status_product AS "Статус чека"
FROM Cash_register_receipt AS r
JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
WHERE r.receipt_number = @receipt_number
GROUP BY r.receipt_number, r.sale_date, r.payment_method, r.status_product;

-- Q8.2 
SELECT
    CONCAT_WS(' ', last_name, first_name, middle_name) AS "ПІБ покупця",
    address AS "Адреса проживання покупця",
    DATE_FORMAT(birthday, '%d.%m.%Y') AS "Дата народження покупця",
    number_passport AS "Номер паспорта покупця",
    phone AS "Номер телефону покупця",
    description_return AS "Опис причини повернення",
    admin_name AS "ФОП",
    cost AS "Сума коштів",
    DATE_FORMAT(cost_date, '%d.%m.%Y') AS "Дата купівлі товару",
    DATE_FORMAT(return_date, '%d.%m.%Y') AS "Дата повернення товару",
    receipt_number_id AS "Номер чеку",
    payment AS "Тип оплати",
    number_card AS "Номер банківської картки покупця"
FROM Product_return
ORDER BY return_id;

-- Е9 «Робочий графік» 
-- Q9.1 
SET @week_start := '2026-11-02', @f_position := NULL, @f_name := NULL;
SELECT
    w.worker_id AS "№",
    CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) AS "Працівник",
    p.position_name AS "Посада",
    COALESCE(MAX(CASE WHEN ws.shift_date = @week_start
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Пн",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD(@week_start, INTERVAL 1 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Вт",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD(@week_start, INTERVAL 2 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Ср",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD(@week_start, INTERVAL 3 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Чт",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD(@week_start, INTERVAL 4 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Пт",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD(@week_start, INTERVAL 5 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Сб",
    COALESCE(MAX(CASE WHEN ws.shift_date = DATE_ADD(@week_start, INTERVAL 6 DAY)
        THEN CONCAT(TIME_FORMAT(ws.start_time, '%H:%i'), ' - ', TIME_FORMAT(ws.end_time, '%H:%i')) END), 'ВИХІДНИЙ') AS "Нд"
FROM Workers AS w
LEFT JOIN Positions AS p ON p.position_id = w.position_id
LEFT JOIN Work_shifts AS ws
       ON ws.worker_id = w.worker_id
      AND ws.shift_date BETWEEN @week_start AND DATE_ADD(@week_start, INTERVAL 6 DAY)
WHERE w.worker_finish_work IS NULL
  AND p.position_name NOT LIKE 'Власник'
  AND (@f_position IS NULL OR p.position_name = @f_position)
  AND (@f_name IS NULL OR CONCAT_WS(' ', w.worker_last_name, w.worker_first_name, w.worker_middle_name) LIKE CONCAT('%', @f_name, '%'))
GROUP BY w.worker_id, w.worker_last_name, w.worker_first_name, w.worker_middle_name, p.position_name
ORDER BY w.worker_id;

-- Q9.2 
SELECT CONCAT_WS(' ', w.worker_last_name, w.worker_first_name) AS "Працівник",
       DATE_FORMAT(ws.shift_date, '%d.%m.%Y') AS "Дата",
       ROUND(TIME_TO_SEC(TIMEDIFF(ws.end_time, ws.start_time)) / 3600, 1) AS "Годин за зміну",
       ROUND(SUM(TIME_TO_SEC(TIMEDIFF(ws.end_time, ws.start_time)) / 3600)
             OVER (PARTITION BY ws.worker_id ORDER BY ws.shift_date), 1) AS "Годин наростаючим підсумком"
FROM Work_shifts AS ws
JOIN Workers AS w ON w.worker_id = ws.worker_id
WHERE ws.worker_id IN (8, 9)
ORDER BY ws.worker_id, ws.shift_date;

-- Е10 «Список закупівель» 
-- Q10.1 
SELECT
    p.purchase_id AS "№",
    DATE_FORMAT(p.created_at, '%d.%m.%Y %H:%i:%s') AS "Дата",
    CONCAT_WS(' ', s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name) AS "Постачальник",
    s.brand_name AS "Бренд",
    SUM(pi.line_total) AS "Сума закупівлі",
    p.status AS "Статус"
FROM Purchases AS p
JOIN Suppliers AS s ON s.number = p.supplier_id
LEFT JOIN Purchase_items AS pi ON pi.purchase_id = p.purchase_id
GROUP BY p.purchase_id, p.created_at, s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name, s.brand_name, p.status
ORDER BY p.purchase_id DESC;

-- Q10.2 
SELECT
    pi.category AS "Категорія", pi.barcode_id AS "Штрихкод", pi.brand_name_id AS "Бренд",
    pi.human AS "Стать", pi.color AS "Колір", pi.size AS "Розмір", pi.quantity AS "Кількість",
    CONCAT(pi.price_id, ' грн.') AS "Ціна за одиницю",
    CONCAT(pi.line_total, ' грн.') AS "ЗАГАЛЬНА ЦІНА",
    CONCAT_WS(' ', s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name) AS "Постачальник"
FROM Purchase_items AS pi
JOIN Purchases AS p ON pi.purchase_id = p.purchase_id
JOIN Suppliers AS s ON s.number = p.supplier_id
WHERE pi.barcode_id = '4638746387238';

-- Q10.3 
SELECT p.purchase_id AS "№", DATE_FORMAT(p.created_at, '%d.%m.%Y %H:%i:%s') AS "Дата",
       CONCAT_WS(' ', s.supplier_last_name, s.supplier_first_name, s.supplier_middle_name) AS "Постачальник",
       p.status AS "Статус"
FROM Purchases AS p
JOIN Suppliers AS s ON s.number = p.supplier_id
ORDER BY p.purchase_id DESC
LIMIT 5 OFFSET 0;

--  Е11 «Статистика магазину» 
SET @month_start := '2026-11-01';
SET @month_end   := DATE_ADD(@month_start, INTERVAL 1 MONTH);

-- Q11.
WITH receipt_sum AS (
    SELECT r.receipt_number, r.payment_method,
           ROUND(SUM(h.amount_id * h.new_price_id), 2) AS total_cost
    FROM Cash_register_receipt AS r
    JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
    WHERE r.status_product = 'Оплачено'
      AND r.sale_date >= @month_start AND r.sale_date < @month_end
    GROUP BY r.receipt_number, r.payment_method
)
SELECT COALESCE(SUM(total_cost), 0) AS "Загальний виторг",
       COUNT(*) AS "Кількість чеків",
       COALESCE(ROUND(AVG(total_cost), 2), 0) AS "Середній чек",
       COALESCE(MAX(total_cost), 0) AS "Найбільший чек",
       SUM(payment_method = 'Готівка') AS "Готівкою",
       SUM(payment_method = 'Картка') AS "Карткою"
FROM receipt_sum;

-- Q11.2 Продано одиниць і собівартість проданого
SELECT COALESCE(SUM(h.amount_id), 0) AS "Продано одиниць",
       COALESCE(SUM(h.amount_id * s.cost_price), 0) AS "Собівартість проданого"
FROM History_receipts AS h
JOIN Cash_register_receipt AS r ON r.receipt_number = h.receipt_number_id
JOIN Shop_storage AS s ON s.product_id = h.product_id
WHERE r.status_product = 'Оплачено'
  AND r.sale_date >= @month_start AND r.sale_date < @month_end;

-- Q11.3 
SELECT COALESCE((SELECT COUNT(*) FROM Product_return
                 WHERE return_date >= @month_start AND return_date < @month_end), 0) AS "Повернень",
       COALESCE((SELECT SUM(amount) FROM Expenses
                 WHERE expense_date >= @month_start AND expense_date < @month_end), 0) AS "Витрати";

-- Q11.4 
WITH month_sales AS (
    SELECT ROUND(SUM(h.amount_id * h.new_price_id), 2) AS revenue,
           SUM(h.amount_id * s.cost_price) AS cost
    FROM History_receipts AS h
    JOIN Cash_register_receipt AS r ON r.receipt_number = h.receipt_number_id
    JOIN Shop_storage AS s  ON s.product_id  = h.product_id
    WHERE r.status_product = 'Оплачено'
      AND r.sale_date >= @month_start AND r.sale_date < @month_end),
month_expenses AS (
    SELECT COALESCE(SUM(amount), 0) AS expenses
    FROM Expenses
    WHERE expense_date >= @month_start AND expense_date < @month_end)
SELECT ROUND(COALESCE(ms.revenue, 0) - COALESCE(ms.cost, 0), 2) AS "Валовий прибуток",
       ROUND(COALESCE(ms.revenue, 0) - COALESCE(ms.cost, 0) - me.expenses, 2) AS "Чистий прибуток"
FROM month_sales AS ms
CROSS JOIN month_expenses AS me;

-- Q11.5 
SELECT (SELECT COUNT(*) FROM Shop_storage) AS "Усього товарних позицій",
       (SELECT COUNT(*) FROM Shop_storage WHERE COALESCE(amount, 0) > 0 AND status <> 'Продано') AS "Товарів у наявності",
       (SELECT COUNT(*) FROM Shop_storage WHERE COALESCE(amount, 0) = 0 OR status = 'Продано')   AS "Товарів немає в наявності",
       (SELECT COUNT(*) FROM Workers WHERE worker_finish_work IS NULL) AS "Усього працівників",
       (SELECT COUNT(*) FROM Work_shifts
         WHERE shift_date >= @month_start AND shift_date < @month_end) AS "Змін за місяць";

-- Q11.6 
SELECT h.brand_name_id AS "Бренд",
       SUM(h.amount_id) AS "Продано одиниць",
       ROUND(SUM(h.amount_id * h.new_price_id), 2) AS "Виторг",
       RANK() OVER (ORDER BY SUM(h.amount_id * h.new_price_id) DESC) AS "Місце",
       ROUND(100 * SUM(h.amount_id * h.new_price_id)
             / SUM(SUM(h.amount_id * h.new_price_id)) OVER (), 1) AS "Частка, %"
FROM History_receipts AS h
JOIN Cash_register_receipt AS r ON r.receipt_number = h.receipt_number_id
WHERE r.status_product = 'Оплачено'
  AND r.sale_date >= @month_start AND r.sale_date < @month_end
GROUP BY h.brand_name_id
ORDER BY `Місце`, h.brand_name_id;

-- Q11.7 
WITH daily AS (
    SELECT DATE(r.sale_date) AS sale_day,
           COUNT(DISTINCT r.receipt_number) AS receipts,
           ROUND(SUM(h.amount_id * h.new_price_id), 2) AS revenue
    FROM Cash_register_receipt AS r
    JOIN History_receipts AS h ON h.receipt_number_id = r.receipt_number
    WHERE r.status_product = 'Оплачено'
    GROUP BY DATE(r.sale_date)
)
SELECT DATE_FORMAT(sale_day, '%d.%m.%Y') AS "День",
       receipts AS "Чеків",
       revenue AS "Виторг за день",
       SUM(revenue) OVER (ORDER BY sale_day) AS "Наростаючий підсумок",
       revenue - LAG(revenue) OVER (ORDER BY sale_day) AS "Зміна до попереднього дня"
FROM daily
ORDER BY sale_day;

--  Е15 «Пошук та редагування ціни / акції» 
-- Q15.1 
SET @barcode := '2163926490472';
SELECT ss.category AS "Назва товару", ss.brand_name AS "Бренд", ss.color AS "Колір", ss.size AS "Розмір", ss.price AS "ЦІНА", ss.cost_price AS "ЗАКУПІВЕЛЬНА ЦІНА"
FROM Shop_storage AS ss
WHERE ss.barcode = @barcode;

-- Q15.2 
START TRANSACTION;
UPDATE Shop_storage SET price = 749.00 WHERE barcode = @barcode;
SELECT ss.category AS "Назва товару", ss.price AS "ЦІНА (нова)"
FROM Shop_storage AS ss WHERE ss.barcode = @barcode;
ROLLBACK;

-- Q15.3 Акції, що діють у вибраному періоді
SET @period_from := '2026-11-01', @period_to := '2026-11-30';
SELECT
    pr.promotion_name AS "Назва акції",
    pr.discount_type AS "Тип",
    CASE
        WHEN pr.discount_type = 'Відсоток' THEN CONCAT('-', ROUND(pr.discount_value), '%')
        WHEN pr.discount_type = 'Фіксована сума' THEN CONCAT('-', ROUND(pr.discount_value), ' грн.')
        ELSE 'Не вказано'
    END AS "Значення",
    COALESCE(pr.category_id, s.brand_name, 'Не вказано') AS "Категорія/бренд",
    DATE_FORMAT(pr.start_date, '%d.%m.%Y') AS "Початок",
    DATE_FORMAT(pr.end_date, '%d.%m.%Y') AS "Кінець",
    CASE WHEN CURDATE() BETWEEN pr.start_date AND pr.end_date THEN 'Активна'
         WHEN CURDATE() < pr.start_date THEN 'Запланована'
         ELSE 'Завершена' END AS "Статус на сьогодні"
FROM Promotions AS pr
LEFT JOIN Suppliers AS s ON pr.supplier_id = s.number
WHERE pr.start_date <= @period_to AND pr.end_date >= @period_from;

-- Е21 «Меню касира» 
-- Q21.1 
SELECT
    cr.number AS "№", cr.barcode_id AS "Штрихкод", ss.category AS "Категорія", cr.brand_name_id AS "Бренд",
    ss.human AS "Стать", ss.color AS "Колір", ss.size AS "Розмір", cr.amount_id AS "Кількість",
    ss.price AS "Ціна",
    ROUND(ss.price * cr.amount_id * (1 - cr.discount / 100), 2) AS "Сума",
    ss.status AS "Статус"
FROM Cash_register AS cr
LEFT JOIN Shop_storage AS ss ON cr.barcode_id = ss.barcode;

-- Q21.2 
SELECT
    SUM(COALESCE(cr.amount_id, 1)) AS "Загальна кількість позицій",
    CONCAT('-', COALESCE(MAX(cr.discount), 0), '%') AS "Відсоток знижки",
    ROUND(SUM(ss.price * COALESCE(cr.amount_id, 1) * (COALESCE(cr.discount, 0) / 100.0)), 2) AS "Знижка",
    MAX(cr.card) AS "Карта на знижку",
    MAX(cr.discount_existence) AS "Статус знижки",
    ROUND(SUM(ss.price * COALESCE(cr.amount_id, 1) * (1 - COALESCE(cr.discount, 0) / 100)), 2) AS "РАЗОМ"
FROM Cash_register AS cr
LEFT JOIN Shop_storage AS ss ON cr.barcode_id = ss.barcode;
