SELECT 'CREATE DATABASE production_planning TEMPLATE template0'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'production_planning')\gexec

\connect production_planning

CREATE TABLE roles (
    role_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name    VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE job_positions (
    job_position_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name            VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE order_statuses (
    order_status_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name            VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE assignment_statuses (
    assignment_status_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                 VARCHAR(50) UNIQUE NOT NULL
);


CREATE TABLE workshops (
    workshop_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    address     VARCHAR(255) NOT NULL
);

-- Админы, менеджеры, клиенты
CREATE TABLE users (
    user_id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    login         VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role_id       INTEGER NOT NULL CONSTRAINT fk_users_role
                  REFERENCES roles (role_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    first_name    VARCHAR(50) NOT NULL,
    last_name     VARCHAR(50) NOT NULL,
    middle_name   VARCHAR(50)
);

-- Исполнители
CREATE TABLE workers (
    worker_id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    login           VARCHAR(50) UNIQUE NOT NULL,
    password_hash   VARCHAR(255) NOT NULL,
    power           INTEGER NOT NULL CHECK (power BETWEEN 1 AND 23) DEFAULT 8, -- человеко-часы в день
    workshop_id     INTEGER NOT NULL CONSTRAINT fk_workers_workshop
                    REFERENCES workshops (workshop_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    job_position_id INTEGER NOT NULL CONSTRAINT fk_workers_job_position
                    REFERENCES job_positions (job_position_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    salary          NUMERIC(12, 2) CHECK (salary > 0),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE, -- FALSE у уволенного, строку не удаляем, историю назначений сохраняем
    first_name      VARCHAR(50) NOT NULL,
    last_name       VARCHAR(50) NOT NULL,
    middle_name     VARCHAR(50)
);

-- Каталог деталей
CREATE TABLE parts (
    part_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(100) UNIQUE NOT NULL,
    price       NUMERIC(12, 2) NOT NULL CHECK (price > 0),
    labor_hours NUMERIC(6, 2) NOT NULL CHECK (labor_hours > 0)
);

-- Заказ (заявка и заказ объединены)
CREATE TABLE orders (
    order_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id       INTEGER NOT NULL CONSTRAINT fk_orders_client
                    REFERENCES users (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    order_status_id INTEGER NOT NULL CONSTRAINT fk_orders_order_status
                    REFERENCES order_statuses (order_status_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    desired_date    DATE NOT NULL,
    planned_date    DATE, -- плановая дата выставляется позже
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Позиция заказа (M:N заказ <-> деталь)
CREATE TABLE order_items (
    order_item_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id      INTEGER NOT NULL CONSTRAINT fk_order_items_order
                  REFERENCES orders (order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    part_id       INTEGER NOT NULL CONSTRAINT fk_order_items_part
                  REFERENCES parts (part_id) ON DELETE RESTRICT ON UPDATE CASCADE, -- деталь должна быть как в договоре
    quantity      INTEGER NOT NULL CHECK (quantity >= 1) DEFAULT 1,
    price         NUMERIC(12, 2) NOT NULL CHECK (price > 0), -- цена по договору, может отличаться от фактической суммы деталей в актуальный момент времени
    CONSTRAINT uq_order_items_order_part UNIQUE (order_id, part_id)
);

-- Назначение (кто и сколько штук из позиции делает)
CREATE TABLE assignments (
    assignment_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_item_id        INTEGER NOT NULL CONSTRAINT fk_assignments_order_item
                         REFERENCES order_items (order_item_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    worker_id            INTEGER NOT NULL CONSTRAINT fk_assignments_worker
                         REFERENCES workers (worker_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    quantity             INTEGER NOT NULL CHECK (quantity >= 1) DEFAULT 1,
    assignment_status_id INTEGER NOT NULL CONSTRAINT fk_assignments_assignment_status
                         REFERENCES assignment_statuses (assignment_status_id) ON DELETE RESTRICT ON UPDATE CASCADE, -- назначено → выполняется → выполнено → подтверждено
    confirmed_by         INTEGER CONSTRAINT fk_assignments_confirmed_by
                         REFERENCES users (user_id) ON DELETE RESTRICT ON UPDATE CASCADE, -- менеджер, подтвердивший выполнение, NULL до подтверждения
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
    confirmed_at         TIMESTAMPTZ
);

-- Журнал аудита изменений назначений
CREATE TABLE audit_log (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    assignment_id INTEGER NOT NULL,
    operation VARCHAR(10) NOT NULL CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
    old_data JSONB,
    new_data JSONB,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    changed_by TEXT NOT NULL DEFAULT current_user
);
