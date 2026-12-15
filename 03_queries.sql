SET NAMES utf8mb4;
USE new_shop;

-- Е1 «Дашборд» 
-- Q1.1
SET @p_login = 'd.andriishyn', @p_password = 'Owner#2026';
PREPARE q1_1 FROM '
SELECT a.account_id, a.worker_id, v.full_name, v.role_name
FROM accounts a
JOIN v_worker_card v ON v.worker_id = a.worker_id
WHERE a.login = ?
  AND a.is_active = TRUE
  AND a.password_hash = SHA2(CONCAT(a.password_salt, ?), 256)';
EXECUTE q1_1 USING @p_login, @p_password;
DEALLOCATE PREPARE q1_1;

-- Q1.2
SET @p_date = '2026-12-15';
PREPARE q1_2 FROM '
SELECT
  (SELECT COUNT(*) FROM v_receipt_totals t WHERE DATE(t.sale_date) = ?)                AS receipts_today,
  (SELECT COALESCE(SUM(t.net_total), 0) FROM v_receipt_totals t WHERE DATE(t.sale_date) = ?) AS revenue_today,
  (SELECT COALESCE(SUM(t.net_total), 0) FROM v_receipt_totals t
     WHERE t.sale_date >= DATE_FORMAT(?, "%Y-%m-01") AND t.sale_date < ? + INTERVAL 1 DAY) AS revenue_month,
  (SELECT COUNT(*) FROM v_product_catalog c WHERE c.is_active AND c.stock_status = "Закінчується")  AS low_stock,
  (SELECT COUNT(*) FROM v_product_catalog c WHERE c.is_active AND c.stock_status = "Немає в наявності") AS out_of_stock,
  (SELECT COUNT(*) FROM v_purchase_summary s WHERE s.status = "Очікується")              AS pending_purchases,
  (SELECT COUNT(*) FROM work_shifts ws WHERE ws.shift_date = ?)                           AS workers_on_shift';
EXECUTE q1_2 USING @p_date, @p_date, @p_date, @p_date, @p_date;
DEALLOCATE PREPARE q1_2;

-- Q1.3
SET @p_date = '2026-12-15';
PREPARE q1_3 FROM '
SELECT l.barcode, l.brand_name, l.category, l.size,
       SUM(l.net_qty)   AS sold_qty,
       SUM(l.net_total) AS revenue
FROM v_sales_lines l
WHERE l.sale_date >= ? - INTERVAL 30 DAY AND l.sale_date < ? + INTERVAL 1 DAY
GROUP BY l.product_id, l.barcode, l.brand_name, l.category, l.size
ORDER BY sold_qty DESC, revenue DESC
LIMIT 5';
EXECUTE q1_3 USING @p_date, @p_date;
DEALLOCATE PREPARE q1_3;

-- Q1.4
SET @p_date = '2026-12-15';
PREPARE q1_4 FROM '
SELECT DATE(t.sale_date) AS day, COUNT(*) AS receipts, SUM(t.net_total) AS revenue
FROM v_receipt_totals t
WHERE t.sale_date >= ? - INTERVAL 6 DAY AND t.sale_date < ? + INTERVAL 1 DAY
GROUP BY DATE(t.sale_date)
ORDER BY day';
EXECUTE q1_4 USING @p_date, @p_date;
DEALLOCATE PREPARE q1_4;


-- Е2 «Головне меню» 
-- Q2.1
SET @p_worker_id = 2;
PREPARE q2_1 FROM '
SELECT s.screen_code, s.screen_name
FROM workers w
JOIN positions ps    ON ps.position_id = w.position_id
JOIN role_screens rs ON rs.role_id     = ps.role_id
JOIN screens s       ON s.screen_id    = rs.screen_id
WHERE w.worker_id = ?
ORDER BY s.screen_id';
EXECUTE q2_1 USING @p_worker_id;
DEALLOCATE PREPARE q2_1;

-- Q2.2
SET @p_role_like = '%';
PREPARE q2_2 FROM '
SELECT r.role_name,
       COUNT(rs.screen_id) AS screens_count,
       GROUP_CONCAT(s.screen_code ORDER BY s.screen_id SEPARATOR ", ") AS screens
FROM roles r
LEFT JOIN role_screens rs ON rs.role_id = r.role_id
LEFT JOIN screens s       ON s.screen_id = rs.screen_id
WHERE r.role_name LIKE ?
GROUP BY r.role_id, r.role_name
ORDER BY r.role_id';
EXECUTE q2_2 USING @p_role_like;
DEALLOCATE PREPARE q2_2;


-- Е3 «Працівники магазину» 
-- Q3.1
SET @p_position_id = NULL, @p_name = '', @p_limit = 10, @p_offset = 0;
PREPARE q3_1 FROM '
SELECT v.worker_id, v.full_name, v.position_name, v.phone, v.email,
       v.hire_date, v.login, v.is_active, v.last_login_at
FROM v_worker_card v
WHERE v.dismissal_date IS NULL
  AND (? IS NULL OR v.position_id = ?)
  AND (v.last_name LIKE CONCAT(?, "%") OR v.first_name LIKE CONCAT(?, "%"))
ORDER BY v.last_name, v.first_name
LIMIT ? OFFSET ?';
EXECUTE q3_1 USING @p_position_id, @p_position_id, @p_name, @p_name, @p_limit, @p_offset;
DEALLOCATE PREPARE q3_1;

-- Q3.2 
SET @p_position_id = NULL, @p_name = '', @p_limit = 10;
PREPARE q3_2 FROM '
SELECT COUNT(*) AS total_rows, CEIL(COUNT(*) / ?) AS total_pages
FROM v_worker_card v
WHERE v.dismissal_date IS NULL
  AND (? IS NULL OR v.position_id = ?)
  AND (v.last_name LIKE CONCAT(?, "%") OR v.first_name LIKE CONCAT(?, "%"))';
EXECUTE q3_2 USING @p_limit, @p_position_id, @p_position_id, @p_name, @p_name;
DEALLOCATE PREPARE q3_2;

-- Q3.3
SET @p_min_salary = 0;
PREPARE q3_3 FROM '
SELECT CONCAT(w.last_name, " ", w.first_name) AS worker, ps.position_name, w.salary,
       ROUND(AVG(w.salary) OVER (PARTITION BY w.position_id), 2) AS avg_position_salary,
       RANK() OVER (ORDER BY w.salary DESC) AS salary_rank
FROM workers w
JOIN positions ps ON ps.position_id = w.position_id
WHERE w.dismissal_date IS NULL AND w.salary >= ?
ORDER BY salary_rank, worker';
EXECUTE q3_3 USING @p_min_salary;
DEALLOCATE PREPARE q3_3;

-- Q3.4
START TRANSACTION;
SET @p_dismissal_date = '2026-12-15', @p_worker_id = 9;
PREPARE q3_4 FROM '
UPDATE workers w
LEFT JOIN accounts a ON a.worker_id = w.worker_id
SET w.dismissal_date = ?, a.is_active = FALSE
WHERE w.worker_id = ? AND w.dismissal_date IS NULL';
EXECUTE q3_4 USING @p_dismissal_date, @p_worker_id;
DEALLOCATE PREPARE q3_4;
SELECT worker_id, full_name, dismissal_date, employment_status, is_active FROM v_worker_card WHERE worker_id = 9;  -- перевірка результату
ROLLBACK;


-- Е4 «Склад» 
-- Q4.1
SET @p_category = NULL, @p_gender = 'Жіночий', @p_brand_id = NULL, @p_price_from = 0, @p_price_to = 100000, @p_limit = 12, @p_offset = 0;
PREPARE q4_1 FROM '
SELECT c.barcode, c.category, c.brand_name, c.gender, c.color, c.size,
       c.quantity, c.price, c.promo_price, c.stock_status
FROM v_product_catalog c
WHERE c.is_active = TRUE
  AND (? IS NULL OR c.category = ?)
  AND (? IS NULL OR c.gender = ?)
  AND (? IS NULL OR c.brand_id = ?)
  AND c.price BETWEEN ? AND ?
ORDER BY c.category, c.price
LIMIT ? OFFSET ?';
EXECUTE q4_1 USING @p_category, @p_category, @p_gender, @p_gender, @p_brand_id, @p_brand_id, @p_price_from, @p_price_to, @p_limit, @p_offset;
DEALLOCATE PREPARE q4_1;

-- Q4.2
SET @p_category = NULL, @p_gender = 'Жіночий', @p_brand_id = NULL, @p_price_from = 0, @p_price_to = 100000, @p_limit = 12;
PREPARE q4_2 FROM '
SELECT COUNT(*) AS total_rows, CEIL(COUNT(*) / ?) AS total_pages
FROM v_product_catalog c
WHERE c.is_active = TRUE
  AND (? IS NULL OR c.category = ?)
  AND (? IS NULL OR c.gender = ?)
  AND (? IS NULL OR c.brand_id = ?)
  AND c.price BETWEEN ? AND ?';
EXECUTE q4_2 USING @p_limit, @p_category, @p_category, @p_gender, @p_gender, @p_brand_id, @p_brand_id, @p_price_from, @p_price_to;
DEALLOCATE PREPARE q4_2;

-- Q4.3
SET @p_min_units = 0;
PREPARE q4_3 FROM '
SELECT c.category,
       COUNT(*)        AS models,
       SUM(c.quantity) AS units,
       SUM(c.stock_status <> "В наявності") AS need_restock
FROM v_product_catalog c
WHERE c.is_active = TRUE
GROUP BY c.category
HAVING SUM(c.quantity) >= ?
ORDER BY units DESC';
EXECUTE q4_3 USING @p_min_units;
DEALLOCATE PREPARE q4_3;

-- Q4.4
SET @p_min_units = 0;
PREPARE q4_4 FROM '
SELECT b.brand_name, SUM(p.quantity) AS units,
       SUM(p.quantity * p.cost_price) AS stock_cost,
       SUM(p.quantity * p.price)      AS stock_retail
FROM products p
JOIN brands b ON b.brand_id = p.brand_id
WHERE p.is_active = TRUE
GROUP BY b.brand_id, b.brand_name
HAVING SUM(p.quantity) > ?
ORDER BY stock_cost DESC';
EXECUTE q4_4 USING @p_min_units;
DEALLOCATE PREPARE q4_4;


-- Е5 «Продані товари»
-- Q5.1
SET @p_from = '2026-12-01', @p_to = '2026-12-15', @p_category = NULL, @p_limit = 10, @p_offset = 0;
PREPARE q5_1 FROM '
SELECT l.barcode, l.category, l.brand_name, l.gender, l.color, l.size,
       SUM(l.net_qty)   AS sold_qty,
       SUM(l.net_total) AS revenue,
       MAX(l.sale_date) AS last_sale
FROM v_sales_lines l
WHERE l.sale_date >= ? AND l.sale_date < ? + INTERVAL 1 DAY
  AND (? IS NULL OR l.category = ?)
GROUP BY l.product_id, l.barcode, l.category, l.brand_name, l.gender, l.color, l.size
HAVING SUM(l.net_qty) > 0
ORDER BY sold_qty DESC, revenue DESC
LIMIT ? OFFSET ?';
EXECUTE q5_1 USING @p_from, @p_to, @p_category, @p_category, @p_limit, @p_offset;
DEALLOCATE PREPARE q5_1;

-- Q5.2
SET @p_from = '2026-12-08', @p_to = '2026-12-15';
PREPARE q5_2 FROM '
SELECT c.barcode, c.category, c.brand_name, c.size, c.quantity, c.added_at
FROM v_product_catalog c
WHERE c.is_active = TRUE
  AND c.added_at < ?
  AND NOT EXISTS (SELECT 1 FROM v_sales_lines l
                  WHERE l.product_id = c.product_id
                    AND l.sale_date >= ? AND l.sale_date < ? + INTERVAL 1 DAY)
ORDER BY c.quantity DESC';
EXECUTE q5_2 USING @p_from, @p_from, @p_to;
DEALLOCATE PREPARE q5_2;


-- Е6 «Постачальники» 
-- Q6.1
SET @p_date = '2026-12-15', @p_country = NULL, @p_search = '';
PREPARE q6_1 FROM '
SELECT s.supplier_id, s.company_name,
       CONCAT_WS(" ", s.contact_last_name, s.contact_first_name, s.contact_middle_name) AS contact_person,
       s.phone, s.email, s.country, s.contract_start, s.contract_end, s.contract_amount,
       GROUP_CONCAT(b.brand_name ORDER BY b.brand_name SEPARATOR ", ") AS brands,
       IF(s.contract_end IS NULL OR s.contract_end >= ?, "Діє", "Завершено") AS contract_status
FROM suppliers s
LEFT JOIN brands b ON b.supplier_id = s.supplier_id
WHERE (? IS NULL OR s.country = ?)
  AND (s.company_name LIKE CONCAT("%", ?, "%") OR b.brand_name LIKE CONCAT("%", ?, "%"))
GROUP BY s.supplier_id
ORDER BY s.company_name';
EXECUTE q6_1 USING @p_date, @p_country, @p_country, @p_search, @p_search;
DEALLOCATE PREPARE q6_1;

-- Q6.2
SET @p_from = '2026-09-01';
PREPARE q6_2 FROM '
SELECT s.company_name,
       COUNT(ps.purchase_id) AS purchases,
       COALESCE(SUM(IF(ps.status = "Отримано", ps.total_cost, 0)), 0) AS received_cost,
       MAX(ps.created_at) AS last_purchase
FROM suppliers s
LEFT JOIN v_purchase_summary ps ON ps.supplier_id = s.supplier_id AND ps.created_at >= ?
GROUP BY s.supplier_id, s.company_name
ORDER BY received_cost DESC';
EXECUTE q6_2 USING @p_from;
DEALLOCATE PREPARE q6_2;

-- Q6.3
SET @p_status = 'Очікується';
PREPARE q6_3 FROM '
SELECT s.company_name, s.phone, s.email
FROM suppliers s
WHERE EXISTS (SELECT 1 FROM purchases pu
              WHERE pu.supplier_id = s.supplier_id AND pu.status = ?)
ORDER BY s.company_name';
EXECUTE q6_3 USING @p_status;
DEALLOCATE PREPARE q6_3;


-- Е7 «Історія чеків» 
-- Q7.1 
SET @p_from = '2026-12-08', @p_to = '2026-12-15', @p_status = NULL, @p_payment = NULL, @p_receipt_id = NULL, @p_limit = 10, @p_offset = 0;
PREPARE q7_1 FROM '
SELECT t.receipt_id, t.sale_date, t.cashier_name, t.payment_method,
       t.items_count, t.total, t.returned_amount, t.status
FROM v_receipt_totals t
WHERE t.sale_date >= ? AND t.sale_date < ? + INTERVAL 1 DAY
  AND (? IS NULL OR t.status = ?)
  AND (? IS NULL OR t.payment_method = ?)
  AND (? IS NULL OR t.receipt_id = ?)
ORDER BY t.sale_date DESC
LIMIT ? OFFSET ?';
EXECUTE q7_1 USING @p_from, @p_to, @p_status, @p_status, @p_payment, @p_payment, @p_receipt_id, @p_receipt_id, @p_limit, @p_offset;
DEALLOCATE PREPARE q7_1;

-- Q7.2
SET @p_from = '2026-12-08', @p_to = '2026-12-15', @p_status = NULL, @p_payment = NULL, @p_limit = 10;
PREPARE q7_2 FROM '
SELECT COUNT(*) AS total_rows, CEIL(COUNT(*) / ?) AS total_pages,
       SUM(t.total) AS total_sum, SUM(t.returned_amount) AS returned_sum
FROM v_receipt_totals t
WHERE t.sale_date >= ? AND t.sale_date < ? + INTERVAL 1 DAY
  AND (? IS NULL OR t.status = ?)
  AND (? IS NULL OR t.payment_method = ?)';
EXECUTE q7_2 USING @p_limit, @p_from, @p_to, @p_status, @p_status, @p_payment, @p_payment;
DEALLOCATE PREPARE q7_2;


-- Е8 «Заява на повернення товару»
-- Q8.1
SET @p_date = '2026-12-15', @p_receipt_id = 1142;
PREPARE q8_1 FROM '
SELECT l.receipt_item_id, l.barcode, l.brand_name, l.category, l.size,
       l.quantity, l.returned_qty, l.net_qty AS can_return,
       ROUND(l.line_total / l.quantity, 2) AS paid_per_unit,
       DATEDIFF(?, l.sale_date) AS days_since_sale
FROM v_sales_lines l
WHERE l.receipt_id = ? AND l.net_qty > 0';
EXECUTE q8_1 USING @p_date, @p_receipt_id;
DEALLOCATE PREPARE q8_1;

-- Q8.2
SET @p_from = '2026-10-01', @p_to = '2026-12-15';
PREPARE q8_2 FROM '
SELECT pr.return_id, pr.return_date, pr.receipt_id,
       CONCAT_WS(" ", pr.customer_last_name, pr.customer_first_name, pr.customer_middle_name) AS customer,
       pr.customer_phone, pr.reason, pr.refund_method,
       IF(pr.card_last4 IS NULL, "—", CONCAT("**** ", pr.card_last4)) AS card,
       pr.refund_amount, SUM(ri.quantity) AS items_returned,
       CONCAT(w.last_name, " ", LEFT(w.first_name, 1), ".") AS processed_by
FROM product_returns pr
JOIN return_items ri ON ri.return_id = pr.return_id
JOIN workers w       ON w.worker_id  = pr.processed_by
WHERE pr.return_date >= ? AND pr.return_date < ? + INTERVAL 1 DAY
GROUP BY pr.return_id
ORDER BY pr.return_date DESC';
EXECUTE q8_2 USING @p_from, @p_to;
DEALLOCATE PREPARE q8_2;


-- Е9 «Робочий графік працівників» 
-- Q9.1
SET @p_week_start = '2026-12-14', @p_position_id = NULL;
PREPARE q9_1 FROM '
SELECT v.full_name, v.position_name,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 0 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS mon,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 1 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS tue,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 2 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS wed,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 3 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS thu,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 4 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS fri,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 5 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS sat,
  MAX(CASE WEEKDAY(ws.shift_date) WHEN 6 THEN CONCAT(TIME_FORMAT(ws.start_time, "%H:%i"), "–", TIME_FORMAT(ws.end_time, "%H:%i")) END) AS sun
FROM work_shifts ws
JOIN v_worker_card v ON v.worker_id = ws.worker_id
WHERE ws.shift_date BETWEEN ? AND ? + INTERVAL 6 DAY
  AND (? IS NULL OR v.position_id = ?)
GROUP BY v.worker_id, v.full_name, v.position_name
ORDER BY v.position_name, v.full_name';
EXECUTE q9_1 USING @p_week_start, @p_week_start, @p_position_id, @p_position_id;
DEALLOCATE PREPARE q9_1;

-- Q9.2
SET @p_worker_id = 4, @p_month = '2026-12-01';
PREPARE q9_2 FROM '
SELECT v.full_name, ws.shift_date,
       ROUND(TIME_TO_SEC(TIMEDIFF(ws.end_time, ws.start_time)) / 3600, 2) AS hours,
       ROUND(SUM(TIME_TO_SEC(TIMEDIFF(ws.end_time, ws.start_time)) / 3600)
             OVER (PARTITION BY ws.worker_id ORDER BY ws.shift_date), 2) AS hours_running
FROM work_shifts ws
JOIN v_worker_card v ON v.worker_id = ws.worker_id
WHERE ws.worker_id = ? AND ws.shift_date >= ? AND ws.shift_date < ? + INTERVAL 1 MONTH
ORDER BY ws.shift_date';
EXECUTE q9_2 USING @p_worker_id, @p_month, @p_month;
DEALLOCATE PREPARE q9_2;

-- Q9.3
SET @p_week_start = '2026-12-14';
PREPARE q9_3 FROM '
SELECT sh.weekday, sh.open_time, sh.close_time,
       COUNT(ws.shift_id) AS staff_on_shift
FROM store_hours sh
LEFT JOIN work_shifts ws ON WEEKDAY(ws.shift_date) + 1 = sh.weekday
                        AND ws.shift_date BETWEEN ? AND ? + INTERVAL 6 DAY
GROUP BY sh.weekday, sh.open_time, sh.close_time
ORDER BY sh.weekday';
EXECUTE q9_3 USING @p_week_start, @p_week_start;
DEALLOCATE PREPARE q9_3;


-- Е10 «Список закупівель» 
-- Q10.1
SET @p_from = '2026-09-01', @p_to = '2026-12-15', @p_status = NULL, @p_supplier_id = NULL, @p_limit = 10, @p_offset = 0;
PREPARE q10_1 FROM '
SELECT ps.purchase_id, ps.created_at, ps.company_name, ps.created_by_name,
       ps.positions_count, ps.items_count, ps.total_cost, ps.status, ps.received_at
FROM v_purchase_summary ps
WHERE ps.created_at >= ? AND ps.created_at < ? + INTERVAL 1 DAY
  AND (? IS NULL OR ps.status = ?)
  AND (? IS NULL OR ps.supplier_id = ?)
ORDER BY ps.created_at DESC
LIMIT ? OFFSET ?';
EXECUTE q10_1 USING @p_from, @p_to, @p_status, @p_status, @p_supplier_id, @p_supplier_id, @p_limit, @p_offset;
DEALLOCATE PREPARE q10_1;

-- Q10.2
SET @p_from = '2026-09-01', @p_to = '2026-12-15', @p_status = NULL, @p_supplier_id = NULL, @p_limit = 10;
PREPARE q10_2 FROM '
SELECT COUNT(*) AS total_rows, CEIL(COUNT(*) / ?) AS total_pages, SUM(ps.total_cost) AS total_cost
FROM v_purchase_summary ps
WHERE ps.created_at >= ? AND ps.created_at < ? + INTERVAL 1 DAY
  AND (? IS NULL OR ps.status = ?)
  AND (? IS NULL OR ps.supplier_id = ?)';
EXECUTE q10_2 USING @p_limit, @p_from, @p_to, @p_status, @p_status, @p_supplier_id, @p_supplier_id;
DEALLOCATE PREPARE q10_2;

-- Q10.3 
START TRANSACTION;
SET @p_purchase_id = 15;
PREPARE q10_3 FROM '
UPDATE purchases pu
SET pu.status = "Отримано", pu.received_at = NOW()
WHERE pu.purchase_id = ? AND pu.status = "Очікується"';
EXECUTE q10_3 USING @p_purchase_id;
DEALLOCATE PREPARE q10_3;
SELECT purchase_id, status, received_at IS NOT NULL AS has_received_at FROM purchases WHERE purchase_id = 15;  -- перевірка результату
ROLLBACK;


-- Е11 «Статистика магазину» 
-- Q11.1
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_1 FROM '
SELECT COUNT(*)                         AS receipts,
       SUM(t.items_count)               AS items_sold,
       SUM(t.total)                     AS gross_revenue,
       SUM(t.discount_amount)           AS discounts,
       SUM(t.returned_amount)           AS returns_sum,
       SUM(t.net_total)                 AS net_revenue,
       ROUND(AVG(t.total), 2)           AS avg_receipt
FROM v_receipt_totals t
WHERE t.sale_date >= ? AND t.sale_date < ? + INTERVAL 1 DAY';
EXECUTE q11_1 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_1;

-- Q11.2
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_2 FROM '
SELECT l.category, SUM(l.net_qty) AS sold_qty, SUM(l.net_total) AS revenue
FROM v_sales_lines l
WHERE l.sale_date >= ? AND l.sale_date < ? + INTERVAL 1 DAY
GROUP BY l.category
ORDER BY revenue DESC';
EXECUTE q11_2 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_2;

-- Q11.3
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_3 FROM '
SELECT t.payment_method, COUNT(*) AS receipts, SUM(t.net_total) AS revenue,
       ROUND(100 * SUM(t.net_total) / SUM(SUM(t.net_total)) OVER (), 1) AS share_pct
FROM v_receipt_totals t
WHERE t.sale_date >= ? AND t.sale_date < ? + INTERVAL 1 DAY
GROUP BY t.payment_method';
EXECUTE q11_3 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_3;

-- Q11.4
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_4 FROM '
SELECT t.cashier_name, COUNT(*) AS receipts, SUM(t.net_total) AS revenue,
       ROUND(AVG(t.total), 2) AS avg_receipt,
       RANK() OVER (ORDER BY SUM(t.net_total) DESC) AS place
FROM v_receipt_totals t
WHERE t.sale_date >= ? AND t.sale_date < ? + INTERVAL 1 DAY
GROUP BY t.cashier_id, t.cashier_name
ORDER BY place';
EXECUTE q11_4 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_4;

-- Q11.5
SET @p_from = '2026-10-01', @p_to = '2026-12-15';
PREPARE q11_5 FROM '
SELECT pr.reason, COUNT(*) AS returns_count, SUM(pr.refund_amount) AS refund_sum
FROM product_returns pr
WHERE pr.return_date >= ? AND pr.return_date < ? + INTERVAL 1 DAY
GROUP BY pr.reason
ORDER BY returns_count DESC, refund_sum DESC';
EXECUTE q11_5 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_5;

-- Q11.6
SET @p_from = '2026-11-01', @p_to = '2026-11-30', @p_limit = 8;
PREPARE q11_6 FROM '
SELECT l.brand_name, SUM(l.net_total) AS revenue,
       RANK() OVER (ORDER BY SUM(l.net_total) DESC) AS place,
       ROUND(100 * SUM(l.net_total) / SUM(SUM(l.net_total)) OVER (), 1) AS share_pct
FROM v_sales_lines l
WHERE l.sale_date >= ? AND l.sale_date < ? + INTERVAL 1 DAY
GROUP BY l.brand_name
ORDER BY place
LIMIT ?';
EXECUTE q11_6 USING @p_from, @p_to, @p_limit;
DEALLOCATE PREPARE q11_6;

-- Q11.7
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_7 FROM '
WITH daily AS (
  SELECT DATE(t.sale_date) AS day, SUM(t.net_total) AS revenue
  FROM v_receipt_totals t
  WHERE t.sale_date >= ? AND t.sale_date < ? + INTERVAL 1 DAY
  GROUP BY DATE(t.sale_date))
SELECT d.day, d.revenue,
       SUM(d.revenue) OVER (ORDER BY d.day) AS running_total,
       d.revenue - LAG(d.revenue) OVER (ORDER BY d.day) AS diff_prev_day
FROM daily d
ORDER BY d.day';
EXECUTE q11_7 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_7;

-- Q11.8
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_8 FROM '
WITH sales AS (
  SELECT SUM(l.net_total) AS revenue, SUM(l.net_qty * p.cost_price) AS cogs
  FROM v_sales_lines l
  JOIN products p ON p.product_id = l.product_id
  WHERE l.sale_date >= ? AND l.sale_date < ? + INTERVAL 1 DAY),
costs AS (
  SELECT SUM(e.amount) AS expenses
  FROM expenses e
  WHERE e.expense_date BETWEEN ? AND ?)
SELECT s.revenue, s.cogs, c.expenses, s.revenue - s.cogs - c.expenses AS profit
FROM sales s CROSS JOIN costs c';
EXECUTE q11_8 USING @p_from, @p_to, @p_from, @p_to;
DEALLOCATE PREPARE q11_8;

-- Q11.9
SET @p_from = '2026-11-01', @p_to = '2026-11-30';
PREPARE q11_9 FROM '
SELECT e.category, COUNT(e.expense_id) AS records, SUM(e.amount) AS amount,
       GROUP_CONCAT(e.description ORDER BY e.expense_date SEPARATOR "; ") AS details
FROM expenses e
WHERE e.expense_date BETWEEN ? AND ?
GROUP BY e.category
ORDER BY amount DESC';
EXECUTE q11_9 USING @p_from, @p_to;
DEALLOCATE PREPARE q11_9;


-- Е12 «Створення / редагування працівника» 
-- Q12.1
SET @p_role_like = '%';
PREPARE q12_1 FROM '
SELECT ps.position_id, ps.position_name, r.role_name
FROM positions ps
JOIN roles r ON r.role_id = ps.role_id
WHERE r.role_name LIKE ?
ORDER BY ps.position_id';
EXECUTE q12_1 USING @p_role_like;
DEALLOCATE PREPARE q12_1;

-- Q12.2 
SET @p_login = 'o.marchuk', @p_phone = '+380671234590', @p_passport = '412578903';
PREPARE q12_2 FROM '
SELECT EXISTS (SELECT 1 FROM accounts a WHERE a.login = ?)            AS login_taken,
       EXISTS (SELECT 1 FROM workers w WHERE w.phone = ?)             AS phone_taken,
       EXISTS (SELECT 1 FROM workers w WHERE w.passport_number = ?)   AS passport_taken';
EXECUTE q12_2 USING @p_login, @p_phone, @p_passport;
DEALLOCATE PREPARE q12_2;

-- Q12.3
START TRANSACTION;
SET @p_last_name = 'Марчук', @p_first_name = 'Ольга', @p_middle_name = 'Василівна', @p_position_id = 4, @p_phone = '+380671234590', @p_email = 'olha.marchuk@fashion-clothes.com.ua', @p_address = 'м. Коломия, вул. Січових Стрільців, 14', @p_birth_date = '2003-05-09', @p_passport = '412578903', @p_hire_date = '2026-12-16', @p_salary = 19500;
PREPARE q12_3 FROM '
INSERT INTO workers (last_name, first_name, middle_name, position_id, phone, email, address,
                     birth_date, passport_number, hire_date, salary)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
EXECUTE q12_3 USING @p_last_name, @p_first_name, @p_middle_name, @p_position_id, @p_phone, @p_email, @p_address, @p_birth_date, @p_passport, @p_hire_date, @p_salary;
DEALLOCATE PREPARE q12_3;

-- Q12.4
SET @p_login = 'o.marchuk', @p_salt = '7c1e9a40b2d65f13', @p_password = 'Marchuk#2026';
PREPARE q12_4 FROM '
INSERT INTO accounts (worker_id, login, password_salt, password_hash)
VALUES (LAST_INSERT_ID(), ?, ?, SHA2(CONCAT(?, ?), 256))';
EXECUTE q12_4 USING @p_login, @p_salt, @p_salt, @p_password;
DEALLOCATE PREPARE q12_4;
SELECT v.worker_id, v.full_name, v.position_name, v.login, LEFT(a.password_hash, 16) AS hash_prefix FROM v_worker_card v JOIN accounts a ON a.worker_id = v.worker_id WHERE v.login = "o.marchuk";  -- перевірка результату
ROLLBACK;

-- Q12.5
SET @p_worker_id = 6;
PREPARE q12_5 FROM '
SELECT w.worker_id, w.last_name, w.first_name, w.middle_name, w.position_id, w.phone, w.email,
       w.address, w.birth_date, w.passport_number, w.hire_date, w.salary
FROM workers w
WHERE w.worker_id = ?';
EXECUTE q12_5 USING @p_worker_id;
DEALLOCATE PREPARE q12_5;

-- Q12.6
START TRANSACTION;
SET @p_position_id = 4, @p_phone = '+380930000606', @p_salary = 21500, @p_worker_id = 6;
PREPARE q12_6 FROM '
UPDATE workers w
SET w.position_id = ?, w.phone = ?, w.salary = ?
WHERE w.worker_id = ? AND w.dismissal_date IS NULL';
EXECUTE q12_6 USING @p_position_id, @p_phone, @p_salary, @p_worker_id;
DEALLOCATE PREPARE q12_6;
SELECT worker_id, phone, salary FROM workers WHERE worker_id = 6;  -- перевірка результату
ROLLBACK;


-- Е13 «Звільнені працівники» 
-- Q13.1
SET @p_from = '2025-01-01', @p_to = '2026-12-15';
PREPARE q13_1 FROM '
SELECT v.full_name, v.position_name, v.hire_date, v.dismissal_date,
       TIMESTAMPDIFF(MONTH, v.hire_date, v.dismissal_date) AS months_worked,
       v.login, v.is_active
FROM v_worker_card v
WHERE v.dismissal_date BETWEEN ? AND ?
ORDER BY v.dismissal_date DESC';
EXECUTE q13_1 USING @p_from, @p_to;
DEALLOCATE PREPARE q13_1;

-- Q13.2
SET @p_to = '2026-12-15';
PREPARE q13_2 FROM '
SELECT YEAR(v.dismissal_date) AS year, COUNT(*) AS dismissed,
       GROUP_CONCAT(v.last_name ORDER BY v.dismissal_date SEPARATOR ", ") AS names
FROM v_worker_card v
WHERE v.dismissal_date IS NOT NULL AND v.dismissal_date <= ?
GROUP BY YEAR(v.dismissal_date)
ORDER BY year';
EXECUTE q13_2 USING @p_to;
DEALLOCATE PREPARE q13_2;


-- Е14 «Реєстрація постачальника» 
-- Q14.1
SET @p_company = 'ТОВ «Скандинавський Стиль»', @p_phone = '+380442309988', @p_email = 'info@scandi-style.com.ua';
PREPARE q14_1 FROM '
SELECT EXISTS (SELECT 1 FROM suppliers s
               WHERE s.company_name = ? OR s.phone = ? OR s.email = ?) AS duplicate_found';
EXECUTE q14_1 USING @p_company, @p_phone, @p_email;
DEALLOCATE PREPARE q14_1;

-- Q14.2
START TRANSACTION;
SET @p_company = 'ТОВ «Скандинавський Стиль»', @p_contact_last = 'Ковбасюк', @p_contact_first = 'Ярина', @p_contact_middle = 'Олегівна', @p_phone = '+380442309988', @p_email = 'info@scandi-style.com.ua', @p_country = 'Данія', @p_contract_start = '2026-12-16', @p_contract_end = NULL, @p_amount = 350000;
PREPARE q14_2 FROM '
INSERT INTO suppliers (company_name, contact_last_name, contact_first_name, contact_middle_name,
                       phone, email, country, contract_start, contract_end, contract_amount)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
EXECUTE q14_2 USING @p_company, @p_contact_last, @p_contact_first, @p_contact_middle, @p_phone, @p_email, @p_country, @p_contract_start, @p_contract_end, @p_amount;
DEALLOCATE PREPARE q14_2;

-- Q14.3
SET @p_brand_name = 'Only';
PREPARE q14_3 FROM '
INSERT INTO brands (brand_name, supplier_id)
VALUES (?, LAST_INSERT_ID())';
EXECUTE q14_3 USING @p_brand_name;
DEALLOCATE PREPARE q14_3;
SELECT s.company_name, s.country, b.brand_name FROM suppliers s JOIN brands b ON b.supplier_id = s.supplier_id WHERE b.brand_name = "Only";  -- перевірка результату
ROLLBACK;

-- Q14.4
START TRANSACTION;
SET @p_contract_end = '2027-12-31', @p_amount = 2100000, @p_phone = '+380442301101', @p_supplier_id = 1;
PREPARE q14_4 FROM '
UPDATE suppliers s
SET s.contract_end = ?, s.contract_amount = ?, s.phone = ?
WHERE s.supplier_id = ?';
EXECUTE q14_4 USING @p_contract_end, @p_amount, @p_phone, @p_supplier_id;
DEALLOCATE PREPARE q14_4;
SELECT supplier_id, company_name, contract_end, contract_amount FROM suppliers WHERE supplier_id = 1;  -- перевірка результату
ROLLBACK;


-- Е15 «Пошук і зміна ціни товару» 
-- Q15.1
SET @p_barcode = '', @p_brand = 'Zara';
PREPARE q15_1 FROM '
SELECT c.product_id, c.barcode, c.brand_name, c.category, c.size, c.quantity,
       c.price, c.promotion_name, c.promo_pct, c.promo_price
FROM v_product_catalog c
WHERE c.barcode = ? OR c.brand_name LIKE CONCAT(?, "%")
ORDER BY c.brand_name, c.category';
EXECUTE q15_1 USING @p_barcode, @p_brand;
DEALLOCATE PREPARE q15_1;

-- Q15.2
START TRANSACTION;
SET @p_new_price = 2999, @p_product_id = 4;
PREPARE q15_2 FROM '
UPDATE products p
SET p.price = ?
WHERE p.product_id = ?';
EXECUTE q15_2 USING @p_new_price, @p_product_id;
DEALLOCATE PREPARE q15_2;
SELECT product_id, barcode, price, promo_price FROM v_product_catalog WHERE product_id = 4;  -- перевірка результату
ROLLBACK;

-- Q15.3
SET @p_date = '2026-12-15';
PREPARE q15_3 FROM '
SELECT pr.promotion_name, pr.discount_pct, COALESCE(pr.category, "усі") AS category,
       COALESCE(b.brand_name, "усі") AS brand, pr.start_date, pr.end_date,
       (SELECT COUNT(*) FROM v_product_catalog c WHERE c.promotion_id = pr.promotion_id) AS products_now
FROM promotions pr
LEFT JOIN brands b ON b.brand_id = pr.brand_id
WHERE ? BETWEEN pr.start_date AND pr.end_date
ORDER BY pr.discount_pct DESC';
EXECUTE q15_3 USING @p_date;
DEALLOCATE PREPARE q15_3;


-- Е16 «Створення / редагування акції» 
-- Q16.1
SET @p_brand = '';
PREPARE q16_1 FROM '
SELECT b.brand_id, b.brand_name
FROM brands b
WHERE b.brand_name LIKE CONCAT(?, "%")
ORDER BY b.brand_name';
EXECUTE q16_1 USING @p_brand;
DEALLOCATE PREPARE q16_1;

-- Q16.2
SET @p_end = '2027-01-15', @p_start = '2027-01-02', @p_category = 'Светр', @p_brand_id = NULL;
PREPARE q16_2 FROM '
SELECT pr.promotion_name, pr.start_date, pr.end_date, pr.discount_pct
FROM promotions pr
WHERE pr.start_date <= ? AND pr.end_date >= ?
  AND (pr.category <=> ? OR pr.category IS NULL)
  AND (pr.brand_id <=> ? OR pr.brand_id IS NULL)
  AND EXISTS (SELECT 1 FROM products p
              WHERE (pr.category IS NULL OR p.category = pr.category)
                AND (pr.brand_id IS NULL OR p.brand_id = pr.brand_id))';
EXECUTE q16_2 USING @p_end, @p_start, @p_category, @p_brand_id;
DEALLOCATE PREPARE q16_2;

-- Q16.3
START TRANSACTION;
SET @p_name = 'Теплі светри', @p_pct = 15, @p_category = 'Светр', @p_brand_id = NULL, @p_start = '2027-01-02', @p_end = '2027-01-15';
PREPARE q16_3 FROM '
INSERT INTO promotions (promotion_name, discount_pct, category, brand_id, start_date, end_date)
VALUES (?, ?, ?, ?, ?, ?)';
EXECUTE q16_3 USING @p_name, @p_pct, @p_category, @p_brand_id, @p_start, @p_end;
DEALLOCATE PREPARE q16_3;

-- Q16.4
SET @p_pct = 20, @p_end = '2027-01-20', @p_date = '2026-12-15';
PREPARE q16_4 FROM '
UPDATE promotions pr
SET pr.discount_pct = ?, pr.end_date = ?
WHERE pr.promotion_id = LAST_INSERT_ID() AND pr.start_date > ?';
EXECUTE q16_4 USING @p_pct, @p_end, @p_date;
DEALLOCATE PREPARE q16_4;
SELECT promotion_name, discount_pct, category, start_date, end_date FROM promotions WHERE promotion_name = "Теплі светри";  -- перевірка результату
ROLLBACK;


-- Е17 «Історія акцій» 
-- Q17.1. Історія акцій зі статусом і результатами продажів
SET @p_date = '2026-12-15', @p_from = '2026-08-01', @p_to = '2027-12-31';
PREPARE q17_1 FROM '
SELECT pr.promotion_id, pr.promotion_name, pr.discount_pct,
       COALESCE(pr.category, "усі") AS category, COALESCE(b.brand_name, "усі") AS brand,
       pr.start_date, pr.end_date,
       CASE WHEN ? < pr.start_date THEN "Запланована"
            WHEN ? > pr.end_date   THEN "Завершена" ELSE "Діє" END AS state,
       COUNT(i.receipt_item_id) AS sold_lines,
       COALESCE(SUM(i.quantity * i.unit_price - i.line_total), 0) AS discount_given
FROM promotions pr
LEFT JOIN brands b        ON b.brand_id     = pr.brand_id
LEFT JOIN receipt_items i ON i.promotion_id = pr.promotion_id
WHERE pr.end_date >= ? AND pr.start_date <= ?
GROUP BY pr.promotion_id, b.brand_name
ORDER BY pr.start_date DESC';
EXECUTE q17_1 USING @p_date, @p_date, @p_from, @p_to;
DEALLOCATE PREPARE q17_1;

-- Q17.2
SET @p_date = '2026-12-15', @p_promotion_id = 11;
PREPARE q17_2 FROM '
SELECT pr.promotion_id, pr.promotion_name, pr.start_date, pr.end_date,
       (SELECT COUNT(*) FROM receipt_items i WHERE i.promotion_id = pr.promotion_id) AS used_in_receipts,
       IF(pr.start_date > ? AND NOT EXISTS (SELECT 1 FROM receipt_items i
                                            WHERE i.promotion_id = pr.promotion_id),
          "Можна видалити", "Видалення заборонено") AS delete_status
FROM promotions pr
WHERE pr.promotion_id = ?';
EXECUTE q17_2 USING @p_date, @p_promotion_id;
DEALLOCATE PREPARE q17_2;

-- Q17.3
START TRANSACTION;
SET @p_promotion_id = 11, @p_date = '2026-12-15';
PREPARE q17_3 FROM '
DELETE FROM promotions
WHERE promotion_id = ?
  AND start_date > ?
  AND NOT EXISTS (SELECT 1 FROM receipt_items i WHERE i.promotion_id = ?)';
EXECUTE q17_3 USING @p_promotion_id, @p_date, @p_promotion_id;
DEALLOCATE PREPARE q17_3;
SELECT COUNT(*) AS left_with_id_11 FROM promotions WHERE promotion_id = 11;  -- перевірка результату
ROLLBACK;


-- Е18 «Деталі чека» 
-- Q18.1
SET @p_receipt_id = 1080;
PREPARE q18_1 FROM '
SELECT t.receipt_id, t.sale_date, t.cashier_name, t.payment_method, t.has_discount_card,
       t.status, t.subtotal, t.discount_amount, t.total, t.returned_amount, t.net_total
FROM v_receipt_totals t
WHERE t.receipt_id = ?';
EXECUTE q18_1 USING @p_receipt_id;
DEALLOCATE PREPARE q18_1;

-- Q18.2
SET @p_receipt_id = 1080;
PREPARE q18_2 FROM '
SELECT l.barcode, l.brand_name, l.category, l.color, l.size, l.quantity, l.unit_price,
       l.discount_pct, pr.promotion_name, l.line_total, l.returned_qty
FROM v_sales_lines l
LEFT JOIN promotions pr ON pr.promotion_id = l.promotion_id
WHERE l.receipt_id = ?
ORDER BY l.receipt_item_id';
EXECUTE q18_2 USING @p_receipt_id;
DEALLOCATE PREPARE q18_2;

-- Q18.3
SET @p_receipt_id = 1080;
PREPARE q18_3 FROM '
SELECT pr.return_id, pr.return_date, pr.reason, pr.refund_amount,
       GROUP_CONCAT(CONCAT(l.brand_name, " ", l.category, " × ", ri.quantity) SEPARATOR "; ") AS items
FROM product_returns pr
JOIN return_items ri  ON ri.return_id = pr.return_id
JOIN v_sales_lines l  ON l.receipt_item_id = ri.receipt_item_id
WHERE pr.receipt_id = ?
GROUP BY pr.return_id, pr.return_date, pr.reason, pr.refund_amount';
EXECUTE q18_3 USING @p_receipt_id;
DEALLOCATE PREPARE q18_3;


-- Е19 «Створення закупівлі»
-- Q19.1
SET @p_date = '2026-12-15';
PREPARE q19_1 FROM '
SELECT s.supplier_id, s.company_name, s.country
FROM suppliers s
WHERE s.contract_start <= ? AND (s.contract_end IS NULL OR s.contract_end >= ?)
  AND EXISTS (SELECT 1 FROM brands b WHERE b.supplier_id = s.supplier_id)
ORDER BY s.company_name';
EXECUTE q19_1 USING @p_date, @p_date;
DEALLOCATE PREPARE q19_1;

-- Q19.2
SET @p_supplier_id = 2;
PREPARE q19_2 FROM '
SELECT p.product_id, p.barcode, b.brand_name, p.category, p.size, p.quantity, p.cost_price
FROM products p
JOIN brands b ON b.brand_id = p.brand_id
WHERE b.supplier_id = ? AND p.is_active = TRUE
ORDER BY p.quantity, b.brand_name';
EXECUTE q19_2 USING @p_supplier_id;
DEALLOCATE PREPARE q19_2;

-- Q19.3
START TRANSACTION;
SET @p_supplier_id = 2, @p_worker_id = 7;
PREPARE q19_3 FROM '
INSERT INTO purchases (supplier_id, created_by)
VALUES (?, ?)';
EXECUTE q19_3 USING @p_supplier_id, @p_worker_id;
DEALLOCATE PREPARE q19_3;

-- Q19.4
SET @p_qty = 6, @p_product_a = 5, @p_product_b = 15;
PREPARE q19_4 FROM '
INSERT INTO purchase_items (purchase_id, product_id, quantity, cost_price)
SELECT LAST_INSERT_ID(), p.product_id, ?, p.cost_price
FROM products p
WHERE p.product_id IN (?, ?)';
EXECUTE q19_4 USING @p_qty, @p_product_a, @p_product_b;
DEALLOCATE PREPARE q19_4;
SELECT purchase_id, company_name, status, positions_count, items_count, total_cost FROM v_purchase_summary ORDER BY purchase_id DESC LIMIT 1;  -- перевірка результату
ROLLBACK;


-- Е20 «Деталі закупівлі» 
-- Q20.1
SET @p_purchase_id = 14;
PREPARE q20_1 FROM '
SELECT ps.purchase_id, ps.company_name, ps.created_by_name, ps.created_at, ps.received_at,
       ps.status, ps.positions_count, ps.items_count, ps.total_cost
FROM v_purchase_summary ps
WHERE ps.purchase_id = ?';
EXECUTE q20_1 USING @p_purchase_id;
DEALLOCATE PREPARE q20_1;

-- Q20.2
SET @p_purchase_id = 14;
PREPARE q20_2 FROM '
SELECT pi.purchase_item_id, p.barcode, b.brand_name, p.category, p.gender, p.color, p.size,
       pi.quantity, pi.cost_price, pi.line_total
FROM purchase_items pi
JOIN products p ON p.product_id = pi.product_id
JOIN brands b   ON b.brand_id   = p.brand_id
WHERE pi.purchase_id = ?
ORDER BY pi.purchase_item_id';
EXECUTE q20_2 USING @p_purchase_id;
DEALLOCATE PREPARE q20_2;


-- Е21 «Меню касира» 
-- Q21.1
SET @p_has_card = 1, @p_cashier_id = 4;
PREPARE q21_1 FROM '
SELECT ci.cart_item_id, c.barcode, c.brand_name, c.category, c.size, ci.quantity,
       c.price, c.promotion_name,
       LEAST(90, c.promo_pct + IF(?, 5, 0)) AS discount_pct,
       ROUND(ci.quantity * c.price * (100 - LEAST(90, c.promo_pct + IF(?, 5, 0))) / 100, 2) AS line_total,
       ci.added_at
FROM cart_items ci
JOIN v_product_catalog c ON c.product_id = ci.product_id
WHERE ci.cashier_id = ?
ORDER BY ci.added_at';
EXECUTE q21_1 USING @p_has_card, @p_has_card, @p_cashier_id;
DEALLOCATE PREPARE q21_1;

-- Q21.2
SET @p_has_card = 1, @p_cashier_id = 4;
PREPARE q21_2 FROM '
SELECT SUM(ci.quantity) AS items,
       SUM(ci.quantity * c.price) AS subtotal,
       SUM(ci.quantity * c.price) - SUM(ROUND(ci.quantity * c.price *
           (100 - LEAST(90, c.promo_pct + IF(?, 5, 0))) / 100, 2)) AS discount,
       SUM(ROUND(ci.quantity * c.price * (100 - LEAST(90, c.promo_pct + IF(?, 5, 0))) / 100, 2)) AS to_pay
FROM cart_items ci
JOIN v_product_catalog c ON c.product_id = ci.product_id
WHERE ci.cashier_id = ?';
EXECUTE q21_2 USING @p_has_card, @p_has_card, @p_cashier_id;
DEALLOCATE PREPARE q21_2;

-- Q21.3 
START TRANSACTION;
SET @p_cashier_id = 6, @p_qty = 1, @p_barcode = '8649372947362';
PREPARE q21_3 FROM '
INSERT INTO cart_items (cashier_id, product_id, quantity)
SELECT ?, p.product_id, ?
FROM products p
WHERE p.barcode = ? AND p.is_active = TRUE AND p.quantity >= ?
ON DUPLICATE KEY UPDATE quantity = cart_items.quantity + ?';
EXECUTE q21_3 USING @p_cashier_id, @p_qty, @p_barcode, @p_qty, @p_qty;
DEALLOCATE PREPARE q21_3;

-- Q21.4
SET @p_cashier_id = 6, @p_product_id = 5;
PREPARE q21_4 FROM '
DELETE FROM cart_items
WHERE cashier_id = ? AND product_id = ?';
EXECUTE q21_4 USING @p_cashier_id, @p_product_id;
DEALLOCATE PREPARE q21_4;
SELECT COUNT(*) AS cart_rows_cashier_6 FROM cart_items WHERE cashier_id = 6;  -- перевірка результату
ROLLBACK;


-- Е22 «Пошук товару за штрихкодом» 
-- Q22.1
SET @p_barcode = '8649372947362';
PREPARE q22_1 FROM '
SELECT c.barcode, c.brand_name, c.supplier_name, c.category, c.gender, c.color, c.size,
       c.quantity, c.stock_status, c.price, c.promotion_name, c.promo_price
FROM v_product_catalog c
WHERE c.barcode = ?';
EXECUTE q22_1 USING @p_barcode;
DEALLOCATE PREPARE q22_1;

-- Q22.2
SET @p_barcode = '8649372947362';
PREPARE q22_2 FROM '
SELECT c.barcode, c.color, c.size, c.quantity, c.promo_price
FROM v_product_catalog c
JOIN products p ON p.barcode = ?
WHERE c.brand_id = p.brand_id AND c.category = p.category
  AND c.product_id <> p.product_id AND c.quantity > 0
ORDER BY c.size';
EXECUTE q22_2 USING @p_barcode;
DEALLOCATE PREPARE q22_2;


-- Е23 «Внесення нового товару» 
-- Q23.1
SET @p_barcode = '4820001234561';
PREPARE q23_1 FROM '
SELECT EXISTS (SELECT 1 FROM products p WHERE p.barcode = ?) AS barcode_exists';
EXECUTE q23_1 USING @p_barcode;
DEALLOCATE PREPARE q23_1;

-- Q23.2
START TRANSACTION;
SET @p_barcode = '4820001234561', @p_brand_id = 15, @p_category = 'Светр', @p_gender = 'Жіночий', @p_color = 'Бежевий', @p_size = 'M', @p_price = 1799, @p_cost = 1050;
PREPARE q23_2 FROM '
INSERT INTO products (barcode, brand_id, category, gender, color, size, quantity, price, cost_price)
VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?)';
EXECUTE q23_2 USING @p_barcode, @p_brand_id, @p_category, @p_gender, @p_color, @p_size, @p_price, @p_cost;
DEALLOCATE PREPARE q23_2;
SELECT barcode, brand_name, category, size, quantity, price, stock_status FROM v_product_catalog WHERE barcode = "4820001234561";  -- перевірка результату
ROLLBACK;

-- Q23.3
SET @p_from = '2026-12-01', @p_limit = 10;
PREPARE q23_3 FROM '
SELECT c.barcode, c.brand_name, c.category, c.gender, c.color, c.size, c.quantity, c.price, c.added_at
FROM v_product_catalog c
WHERE c.added_at >= ?
ORDER BY c.added_at DESC
LIMIT ?';
EXECUTE q23_3 USING @p_from, @p_limit;
DEALLOCATE PREPARE q23_3;

