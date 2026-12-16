BEGIN;

TRUNCATE TABLE
    assignments,
    order_items,
    orders,
    parts,
    workers,
    users,
    workshops,
    assignment_statuses,
    order_statuses,
    job_positions,
    roles
RESTART IDENTITY CASCADE;

INSERT INTO roles (name) VALUES
('администратор'),
('менеджер'),
('клиент');

INSERT INTO job_positions (name) VALUES
('токарь'),
('фрезеровщик'),
('слесарь-сборщик'),
('сварщик'),
('контролёр ОТК');

INSERT INTO order_statuses (name) VALUES
('новый'),
('принят'),
('готов'),
('завершён'),
('отменён');

INSERT INTO assignment_statuses (name) VALUES
('назначено'),
('выполняется'),
('выполнено'),
('подтверждено');

INSERT INTO workshops (name, address) VALUES
('Механический цех', 'г. Казань, ул. Заводская, 1'),
('Сборочный цех', 'г. Казань, ул. Заводская, 2'),
('Цех обработки металлов', 'г. Казань, ул. Заводская, 3'),
('Электромонтажный цех', 'г. Казань, ул. Заводская, 4'),
('Цех финишной обработки', 'г. Казань, ул. Заводская, 5');

INSERT INTO users (login, password_hash, role_id, first_name, last_name, middle_name)
VALUES
('admin', md5('admin'), (SELECT role_id FROM roles WHERE name = 'администратор'), 'Администратор', 'Системный', NULL),
('manager1', md5('manager1'), (SELECT role_id FROM roles WHERE name = 'менеджер'), 'Иван', 'Петров', 'Сергеевич'),
('manager2', md5('manager2'), (SELECT role_id FROM roles WHERE name = 'менеджер'), 'Анна', 'Смирнова', 'Александровна');

WITH names AS (
    SELECT
        ARRAY['Александр', 'Дмитрий', 'Максим', 'Иван', 'Андрей', 'Сергей', 'Михаил', 'Алексей', 'Владимир', 'Николай'] AS first_names,
        ARRAY['Иванов', 'Петров', 'Сидоров', 'Кузнецов', 'Смирнов', 'Попов', 'Волков', 'Морозов', 'Новиков', 'Фёдоров'] AS last_names,
        ARRAY['Сергеевич', 'Андреевич', 'Алексеевич', 'Владимирович', 'Николаевич', 'Иванович', 'Дмитриевич', 'Михайлович', 'Юрьевич', 'Викторович'] AS middle_names
)
INSERT INTO users (login, password_hash, role_id, first_name, last_name, middle_name)
SELECT
    'client' || lpad(g::text, 2, '0'),
    md5('client' || g::text),
    (SELECT role_id FROM roles WHERE name = 'клиент'),
    n.first_names[1 + (g % 10)],
    n.last_names[1 + ((g * 3) % 10)],
    CASE
        WHEN g % 4 = 0 THEN NULL
        ELSE n.middle_names[1 + (g % 10)]
    END
FROM generate_series(1, 30) AS g
CROSS JOIN names n
ORDER BY g;

WITH names AS (
    SELECT
        ARRAY['Пётр', 'Николай', 'Владимир', 'Алексей', 'Сергей', 'Андрей', 'Дмитрий', 'Иван', 'Максим', 'Михаил'] AS first_names,
        ARRAY['Соколов', 'Козлов', 'Лебедев', 'Егоров', 'Павлов', 'Семёнов', 'Голубев', 'Виноградов', 'Богданов', 'Воробьёв'] AS last_names,
        ARRAY['Петрович', 'Николаевич', 'Владимирович', 'Алексеевич', 'Сергеевич', 'Андреевич', 'Дмитриевич', 'Иванович', 'Максимович', 'Михайлович'] AS middle_names
)
INSERT INTO workers (login, password_hash, power, workshop_id, job_position_id, salary, is_active, first_name, last_name, middle_name)
SELECT
    'worker' || lpad(g::text, 2, '0'),
    md5('worker' || g::text),
    4 + (g % 9),
    1 + ((g - 1) % 5),
    1 + ((g - 1) % 5),
    CASE WHEN g % 7 = 0 THEN NULL ELSE 45000 + g * 2500 END,
    g <= 28,
    n.first_names[1 + (g % 10)],
    n.last_names[1 + ((g * 3) % 10)],
    CASE
        WHEN g % 5 = 0 THEN NULL
        ELSE n.middle_names[1 + (g % 10)]
    END
FROM generate_series(1, 30) AS g
CROSS JOIN names n
ORDER BY g;

INSERT INTO parts (name, price, labor_hours) VALUES
('Вал зубчатый', 12500.00, 12.50),
('Шестерня ведущая', 8400.00, 8.00),
('Корпус подшипника', 15600.00, 14.00),
('Кронштейн крепёжный', 3200.00, 3.50),
('Фланец соединительный', 4100.00, 4.00),
('Втулка бронзовая', 1800.00, 2.00),
('Ось ведущая', 6700.00, 6.50),
('Рычаг управления', 2900.00, 3.00),
('Крышка защитная', 1500.00, 1.50),
('Пластина опорная', 2300.00, 2.50),
('Стойка вертикальная', 5200.00, 5.00),
('Муфта упругая', 7600.00, 7.00),
('Шкив приводной', 6900.00, 6.00),
('Блок цилиндров', 42000.00, 35.00),
('Поршень', 9800.00, 9.00),
('Шатун', 11200.00, 10.50),
('Клапан впускной', 2700.00, 2.80),
('Коленчатый вал', 38500.00, 30.00),
('Распределительный вал', 21400.00, 18.00),
('Маховик', 18900.00, 16.00),
('Картер', 27600.00, 22.00),
('Тяга рулевая', 6300.00, 5.50),
('Стабилизатор', 7100.00, 6.20),
('Крестовина', 4500.00, 4.20),
('Подшипниковый узел', 13200.00, 11.00),
('Панель крепления', 3900.00, 3.80),
('Кожух защитный', 5600.00, 5.20),
('Ограничитель', 2100.00, 2.20),
('Уплотнитель', 900.00, 0.80),
('Компенсатор', 8700.00, 7.50);

WITH src AS (
    SELECT
        g,
        TIMESTAMP '2026-01-01 09:00:00' + ((g * 7) % 340) * INTERVAL '1 day' AS created_at,
        CASE
            WHEN g <= 10 THEN 1
            WHEN g <= 40 THEN 2
            WHEN g <= 55 THEN 3
            WHEN g <= 90 THEN 4
            ELSE 5
        END AS status_id,
        4 + ((g * 7) % 27) AS client_id
    FROM generate_series(1, 100) AS g
)
INSERT INTO orders (client_id, order_status_id, desired_date, planned_date, created_at)
SELECT
    client_id,
    status_id,
    (created_at + (20 + (g % 60)) * INTERVAL '1 day')::date,
    CASE
        WHEN status_id IN (2, 3, 4) THEN (created_at + (10 + (g % 30)) * INTERVAL '1 day')::date
        WHEN status_id = 5 AND g % 2 = 0 THEN (created_at + (10 + (g % 30)) * INTERVAL '1 day')::date
        ELSE NULL
    END,
    created_at
FROM src
ORDER BY g;

INSERT INTO order_items (order_id, part_id, quantity, price)
SELECT
    o.order_id,
    p.part_id,
    1 + ((o.order_id + item_no.n * 3) % 8),
    p.price
FROM orders o
CROSS JOIN LATERAL generate_series(1, 1 + ((o.order_id - 1) % 3)) AS item_no(n)
JOIN parts p ON p.part_id = 1 + ((o.order_id * 7 + item_no.n * 11) % 27)
ORDER BY o.order_id, item_no.n;

INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id, confirmed_by, created_at, confirmed_at)
SELECT
    oi.order_item_id,
    1 + ((oi.order_item_id * 5) % 27),
    oi.quantity,
    1 + (oi.order_item_id % 3),
    NULL,
    o.created_at + INTERVAL '1 day',
    NULL
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_status_id = 2
  AND oi.order_id % 3 <> 0
ORDER BY oi.order_item_id;

INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id, confirmed_by, created_at, confirmed_at)
SELECT
    oi.order_item_id,
    1 + ((oi.order_item_id * 5 + s.part_no * 7) % 27),
    CASE
        WHEN oi.quantity >= 2 AND oi.order_item_id % 3 = 0 THEN
            CASE
                WHEN s.part_no = 1 THEN oi.quantity / 2
                ELSE oi.quantity - oi.quantity / 2
            END
        ELSE oi.quantity
    END,
    4,
    2 + ((oi.order_item_id + s.part_no) % 2),
    o.created_at + INTERVAL '1 day',
    o.created_at + INTERVAL '6 days'
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
CROSS JOIN LATERAL generate_series(
    1,
    CASE WHEN oi.quantity >= 2 AND oi.order_item_id % 3 = 0 THEN 2 ELSE 1 END
) AS s(part_no)
WHERE o.order_status_id IN (3, 4)
ORDER BY oi.order_item_id, s.part_no;

COMMIT;
