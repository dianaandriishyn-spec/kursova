SET NAMES utf8mb4;
USE new_shop;

-- I1. Дубль штрихкоду товару
INSERT INTO products (barcode, brand_id, category, gender, color, size, price, cost_price) VALUES ('2049763927100', 3, 'Штани', 'Чоловічий', 'Чорний', 'M', 999, 560);

-- I2. Від’ємна ціна товару
UPDATE products SET price = -5 WHERE product_id = 1;

-- I3. Телефон працівника не у форматі +380XXXXXXXXX
UPDATE workers SET phone = '0671234567' WHERE worker_id = 4;

-- I4. Видалення касира, на якого посилаються обліковий запис і чеки
DELETE FROM workers WHERE worker_id = 4;

-- I5. Позиція чека з неіснуючим товаром
INSERT INTO receipt_items (receipt_id, product_id, quantity, unit_price) VALUES (1, 9999, 1, 100);

-- I6. Повернення на картку без 4 останніх цифр
INSERT INTO product_returns (receipt_id, customer_last_name, customer_first_name, customer_phone, reason, refund_method, card_last4, refund_amount, processed_by) VALUES (1, 'Тест', 'Тест', '+380671112233', 'Тест', 'Картка', NULL, 100, 4);

-- I7. Друга зміна працівника в той самий день
INSERT INTO work_shifts (worker_id, shift_date, start_time, end_time) SELECT worker_id, shift_date, '12:00', '18:00' FROM work_shifts WHERE shift_id = 1;

-- I8. Акція, що закінчується раніше, ніж починається
INSERT INTO promotions (promotion_name, discount_pct, start_date, end_date) VALUES ('Помилкова', 10, '2027-02-10', '2027-02-01');

-- I9. Закупівля зі статусом «Отримано» без дати отримання
INSERT INTO purchases (supplier_id, created_by, status) VALUES (1, 7, 'Отримано');

-- I10. Відкритий пароль замість хешу в accounts
UPDATE accounts SET password_hash = 'owner_pass_1' WHERE account_id = 1;

-- O1. Вхід з правильним паролем (sp_login)
CALL sp_login('d.andriishyn', 'Owner#2026');

-- O2. Вхід з неправильним паролем. Очікується: порожній результат
CALL sp_login('d.andriishyn', 'owner_pass_1');

-- O3. Вхід звільненого працівника (обліковий запис неактивний)
CALL sp_login('p.rudenko', 'Rudenko#2025');

-- O4. Продаж з кошика касира № 4 з дисконтною карткою (sp_checkout)
SELECT product_id, quantity FROM products WHERE product_id IN (2, 13) ORDER BY product_id;
CALL sp_checkout(4, 'Картка', TRUE, @r);
SELECT @r AS receipt_id;
SELECT receipt_id, items_count, subtotal, discount_amount, total FROM v_receipt_totals WHERE receipt_id = @r;
SELECT product_id, quantity FROM products WHERE product_id IN (2, 13) ORDER BY product_id;
SELECT cashier_id, COUNT(*) AS cart_rows FROM cart_items GROUP BY cashier_id;

-- O5. Оплата порожнього кошика
CALL sp_checkout(6, 'Готівка', FALSE, @r);

-- O6. Продаж більшої кількості, ніж на складі: відкат усього чека
SELECT COUNT(*) AS receipts_before FROM receipts;
INSERT INTO cart_items (cashier_id, product_id, quantity) VALUES (6, 5, 1), (6, 9, 50);
CALL sp_checkout(6, 'Готівка', FALSE, @r);
SELECT COUNT(*) AS receipts_after FROM receipts;
DELETE FROM cart_items WHERE cashier_id = 6;

-- O7. Продаж товару, знятого з продажу
INSERT INTO cart_items (cashier_id, product_id, quantity) VALUES (6, 17, 1);
CALL sp_checkout(6, 'Готівка', FALSE, @r);
DELETE FROM cart_items WHERE cashier_id = 6;

-- O8. Часткове повернення: 1 позиція з 2 у чеку (sp_register_return)
SET @rcpt = 1142, @item = (SELECT MIN(receipt_item_id) FROM receipt_items WHERE receipt_id = 1142);
SELECT product_id, quantity FROM products WHERE product_id = (SELECT product_id FROM receipt_items WHERE receipt_item_id = @item);
CALL sp_register_return(@rcpt, JSON_ARRAY(JSON_OBJECT('receipt_item_id', @item, 'quantity', 1)), 'Сорока', 'Ірина', 'Миколаївна', '+380671234567', 'Не підійшов розмір', '4821', 5, @ret);
SELECT return_id, receipt_id, refund_method, card_last4, refund_amount FROM product_returns WHERE return_id = @ret;
SELECT receipt_id, status FROM receipts WHERE receipt_id = @rcpt;
SELECT product_id, quantity FROM products WHERE product_id = (SELECT product_id FROM receipt_items WHERE receipt_item_id = @item);

-- O9. Повторне повернення тієї самої одиниці
CALL sp_register_return(@rcpt, JSON_ARRAY(JSON_OBJECT('receipt_item_id', @item, 'quantity', 1)), 'Сорока', 'Ірина', NULL, '+380671234567', 'Повторно', '4821', 5, @ret2);

-- O10. Повернення через 14+ днів після покупки
CALL sp_register_return(15, JSON_ARRAY(JSON_OBJECT('receipt_item_id', 1, 'quantity', 1)), 'Тест', 'Тест', NULL, '+380671234567', 'Тест', NULL, 5, @ret3);

-- O11. Отримання закупівлі № 15: товар надходить на склад (тригер)
SELECT pi.product_id, p.quantity AS before_qty, pi.quantity AS incoming FROM purchase_items pi JOIN products p ON p.product_id = pi.product_id WHERE pi.purchase_id = 15 ORDER BY pi.product_id;
UPDATE purchases SET status = 'Отримано' WHERE purchase_id = 15;
SELECT pi.product_id, p.quantity AS after_qty FROM purchase_items pi JOIN products p ON p.product_id = pi.product_id WHERE pi.purchase_id = 15 ORDER BY pi.product_id;
SELECT purchase_id, status, received_at IS NOT NULL AS received_at_set FROM purchases WHERE purchase_id = 15;

-- O12. Повернення отриманої закупівлі в статус «Очікується»
UPDATE purchases SET status = 'Очікується', received_at = NULL WHERE purchase_id = 15;

-- O13. Створення облікового запису з коротким паролем
CALL sp_create_account(13, 'h.petruk', '123');

-- O14. Створення облікового запису: у БД лише сіль і хеш
CALL sp_create_account(13, 'h.petruk', 'Petruk#2026');
SELECT login, LENGTH(password_salt) AS salt_len, LENGTH(password_hash) AS hash_len, password_hash = SHA2(CONCAT(password_salt, 'Petruk#2026'), 256) AS hash_ok FROM accounts WHERE login = 'h.petruk';

-- O15. Функція форматування суми
SELECT fn_money(1291997) AS formatted;


-- P1. Касир читає собівартість. Очікується: ERROR 1142
--   mysql -u fc_cashier -p'Cashier#2026' new_shop -e "SELECT cost_price FROM products LIMIT 1"

-- P2. Касир читає каталог (VIEW). Очікується: виконано
--   mysql -u fc_cashier -p'Cashier#2026' new_shop -e "SELECT barcode, price, promo_price FROM v_product_catalog WHERE barcode = '2049763927100'"

-- P3. Касир вставляє чек напряму, оминаючи процедуру. Очікується: ERROR 1142
--   mysql -u fc_cashier -p'Cashier#2026' new_shop -e "INSERT INTO receipts (cashier_id, payment_method) VALUES (5, 'Готівка')"

-- P4. Касир читає хеші паролів. Очікується: ERROR 1142
--   mysql -u fc_cashier -p'Cashier#2026' new_shop -e "SELECT password_hash FROM accounts LIMIT 1"

-- P5. Касир оформлює продаж своєї корзини (sp_checkout). Очікується: виконано: новий чек
--   mysql -u fc_cashier -p'Cashier#2026' new_shop -e "CALL sp_checkout(5, 'Готівка', FALSE, @r)"
--   mysql -u fc_cashier -p'Cashier#2026' new_shop -e "SELECT @r AS receipt_id"

-- P6. Адміністратор читає зарплату. Очікується: ERROR 1143
--   mysql -u fc_admin -p'Admin#2026' new_shop -e "SELECT last_name, salary FROM workers LIMIT 1"

-- P7. Адміністратор читає паспорт. Очікується: ERROR 1143
--   mysql -u fc_admin -p'Admin#2026' new_shop -e "SELECT passport_number FROM workers LIMIT 1"

-- P8. Адміністратор читає дозволені стовпці працівника. Очікується: виконано
--   mysql -u fc_admin -p'Admin#2026' new_shop -e "SELECT last_name, phone FROM workers WHERE worker_id = 4"

-- P9. Адміністратор читає картку працівника (VIEW). Очікується: виконано
--   mysql -u fc_admin -p'Admin#2026' new_shop -e "SELECT full_name, position_name, login FROM v_worker_card WHERE worker_id = 4"

-- P10. Заступник читає суму договору постачальника. Очікується: ERROR 1143
--   mysql -u fc_deputy -p'Deputy#2026' new_shop -e "SELECT company_name, contract_amount FROM suppliers LIMIT 1"

-- P11. Заступник змінює закупівлю. Очікується: ERROR 1142
--   mysql -u fc_deputy -p'Deputy#2026' new_shop -e "UPDATE purchases SET status = 'Скасовано' WHERE purchase_id = 16"

-- P12. Працівник складу змінює постачальника в закупівлі. Очікується: ERROR 1143
--   mysql -u fc_storekeeper -p'Storekeeper#2026' new_shop -e "UPDATE purchases SET supplier_id = 2 WHERE purchase_id = 16"

-- P13. Працівник складу отримує закупівлю № 16. Очікується: виконано; тригер додає товар на склад
--   mysql -u fc_storekeeper -p'Storekeeper#2026' new_shop -e "UPDATE purchases SET status = 'Отримано' WHERE purchase_id = 16"
--   mysql -u fc_storekeeper -p'Storekeeper#2026' new_shop -e "SELECT purchase_id, status FROM purchases WHERE purchase_id = 16"

-- P14. Власник видаляє таблицю. Очікується: ERROR 1142
--   mysql -u fc_owner -p'Owner#2026' new_shop -e "DROP TABLE expenses"

-- P15. Власник читає зарплати. Очікується: виконано
--   mysql -u fc_owner -p'Owner#2026' new_shop -e "SELECT last_name, salary FROM workers WHERE worker_id = 2"
