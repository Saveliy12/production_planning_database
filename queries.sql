-- 1. Топ-10 самых дорогих деталей каталога
SELECT part_id, name, price
FROM parts
WHERE price > 1000
ORDER BY price DESC, name, part_id
LIMIT 10;

-- 2. Заказы с клиентом, статусом и датами
SELECT
    o.order_id,
    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio,
    os.name AS status,
    o.desired_date,
    o.planned_date
FROM orders AS o
JOIN users AS u ON o.client_id = u.user_id
JOIN order_statuses AS os ON o.order_status_id = os.order_status_id
ORDER BY o.order_id;

-- 3. Назначения: рабочий, цех и деталь
SELECT
    a.assignment_id,
    CONCAT_WS(' ', w.last_name, w.first_name, w.middle_name) AS worker_fio,
    ws.name AS workshop_name,
    p.name AS part_name
FROM assignments AS a
JOIN workers AS w ON a.worker_id = w.worker_id
JOIN workshops AS ws ON w.workshop_id = ws.workshop_id
JOIN order_items AS oi ON a.order_item_id = oi.order_item_id
JOIN parts AS p ON oi.part_id = p.part_id
ORDER BY a.assignment_id;

-- 4. Клиенты без заказов
SELECT
    u.user_id,
    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio
FROM users AS u
JOIN roles AS r ON r.role_id = u.role_id
LEFT JOIN orders AS o ON o.client_id = u.user_id
WHERE r.name = 'клиент'
  AND o.order_id IS NULL
ORDER BY u.user_id;

-- 5. Позиции заказов без назначений
SELECT
    oi.order_item_id,
    oi.order_id,
    p.name AS part_name,
    oi.quantity
FROM order_items AS oi
JOIN parts AS p ON p.part_id = oi.part_id
LEFT JOIN assignments AS a ON a.order_item_id = oi.order_item_id
WHERE a.assignment_id IS NULL
ORDER BY oi.order_id, oi.order_item_id;

-- 6. Заказы и их стоимость по статусам (только статусы с более чем 10 заказами)
SELECT
    os.name AS status_name,
    COUNT(DISTINCT o.order_id) AS count_orders,
    COALESCE(SUM(oi.quantity * oi.price), 0) AS total_cost
FROM orders AS o
JOIN order_statuses AS os ON os.order_status_id = o.order_status_id
LEFT JOIN order_items AS oi ON oi.order_id = o.order_id
GROUP BY os.order_status_id, os.name
HAVING COUNT(DISTINCT o.order_id) > 10
ORDER BY count_orders DESC;

-- 7. Цеха: активные рабочие и мощность (суммарная мощность больше 40)
SELECT
    ws.name AS workshop_name,
    COUNT(w.worker_id) AS active_workers,
    SUM(w.power) AS total_power,
    ROUND(AVG(w.power), 1) AS avg_power
FROM workers AS w
JOIN workshops AS ws ON ws.workshop_id = w.workshop_id
WHERE w.is_active = TRUE
GROUP BY ws.workshop_id, ws.name
HAVING SUM(w.power) > 40
ORDER BY total_power DESC;

-- 8. Заказы, стоимость которых выше средней стоимости заказа
SELECT
    o.order_id,
    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio,
    SUM(oi.quantity * oi.price) AS total_cost
FROM orders AS o
JOIN users AS u ON u.user_id = o.client_id
JOIN order_items AS oi ON oi.order_id = o.order_id
GROUP BY o.order_id, u.last_name, u.first_name, u.middle_name
HAVING SUM(oi.quantity * oi.price) > (
    SELECT AVG(order_total)
    FROM (
        SELECT SUM(oi2.quantity * oi2.price) AS order_total
        FROM order_items AS oi2
        GROUP BY oi2.order_id
    ) AS order_totals
)
ORDER BY total_cost DESC;

-- 9. Детали, которые хотя бы раз входили в заказ
SELECT
    part_id,
    name,
    price
FROM parts
WHERE part_id IN (
    SELECT part_id
    FROM order_items
)
ORDER BY part_id;

-- 10. Очередь принятых заказов и их трудоёмкость
WITH order_hours AS (
    SELECT
        o.order_id,
        CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio,
        o.desired_date,
        o.planned_date,
        SUM(oi.quantity * p.labor_hours) AS labor_hours
    FROM orders AS o
    JOIN users AS u ON u.user_id = o.client_id
    JOIN order_statuses AS os ON os.order_status_id = o.order_status_id
    JOIN order_items AS oi ON oi.order_id = o.order_id
    JOIN parts AS p ON p.part_id = oi.part_id
    WHERE os.name = 'принят'
    GROUP BY o.order_id, u.user_id, o.desired_date, o.planned_date
)
SELECT
    order_id,
    client_fio,
    planned_date,
    labor_hours
FROM order_hours
ORDER BY desired_date, order_id;

-- 11. Рейтинг клиентов по сумме заказов
WITH client_totals AS (
    SELECT
        u.user_id,
        CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio,
        COALESCE(SUM(oi.quantity * oi.price), 0) AS total_amount
    FROM users AS u
    JOIN roles AS r ON r.role_id = u.role_id
    LEFT JOIN orders AS o ON o.client_id = u.user_id
    LEFT JOIN order_items AS oi ON oi.order_id = o.order_id
    WHERE r.name = 'клиент'
    GROUP BY u.user_id
)
SELECT
    user_id,
    client_fio,
    total_amount,
    RANK() OVER (ORDER BY total_amount DESC) AS client_rank
FROM client_totals
ORDER BY client_rank, client_fio;

-- 12. Детали каталога, которые ни разу не заказывали
SELECT
    p.part_id,
    p.name,
    p.price
FROM parts AS p
WHERE p.part_id IN (
    SELECT part_id FROM parts
    EXCEPT
    SELECT part_id FROM order_items
)
ORDER BY p.part_id;

-- 13. Заказы: месяц создания, клиент и статус срока
SELECT
    o.order_id,
    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio,
    TO_CHAR(o.created_at, 'YYYY-MM') AS created_month,
    o.desired_date,
    o.planned_date,
    CASE
        WHEN o.planned_date IS NULL THEN 'не запланирован'
        WHEN o.planned_date < CURRENT_DATE THEN 'срок прошёл'
        WHEN o.planned_date <= o.desired_date THEN 'в срок'
        ELSE 'позже желаемой даты'
    END AS deadline_status
FROM orders AS o
JOIN users AS u ON u.user_id = o.client_id
ORDER BY created_month, o.order_id;

-- 14. Сводка по заказам (представление)
CREATE OR REPLACE VIEW v_order_summary AS
SELECT
    o.order_id,
    CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name) AS client_fio,
    os.name AS status_name,
    o.desired_date,
    o.planned_date,
    COUNT(oi.order_item_id) AS item_count,
    COALESCE(SUM(oi.quantity * oi.price), 0) AS total_cost,
    fn_order_labor_hours(o.order_id) AS labor_hours
FROM orders AS o
JOIN users AS u ON u.user_id = o.client_id
JOIN order_statuses AS os ON os.order_status_id = o.order_status_id
LEFT JOIN order_items AS oi ON oi.order_id = o.order_id
GROUP BY o.order_id, u.user_id, os.order_status_id;

SELECT
    order_id,
    client_fio,
    status_name,
    total_cost
FROM v_order_summary
WHERE status_name = 'принят'
ORDER BY total_cost DESC
LIMIT 10;

-- 15. Активные рабочие без назначений
SELECT
    w.worker_id,
    CONCAT_WS(' ', w.last_name, w.first_name, w.middle_name) AS worker_fio,
    ws.name AS workshop_name
FROM workers AS w
JOIN workshops AS ws ON ws.workshop_id = w.workshop_id
WHERE w.is_active = TRUE
  AND NOT EXISTS (
      SELECT 1
      FROM assignments AS a
      WHERE a.worker_id = w.worker_id
  )
ORDER BY w.worker_id;
