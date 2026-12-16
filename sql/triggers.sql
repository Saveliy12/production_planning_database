-- 1. Нельзя удалить начатое назначение
CREATE OR REPLACE FUNCTION fn_check_assignment_delete()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.assignment_status_id IN (
        SELECT assignment_status_id
        FROM assignment_statuses
        WHERE name IN ('выполняется', 'выполнено', 'подтверждено')
    ) THEN
        RAISE EXCEPTION 'Нельзя удалить начатое назначение %', OLD.assignment_id;
    END IF;

    RETURN OLD;
END;
$$;

CREATE TRIGGER trg_assignments_before_delete
BEFORE DELETE ON assignments
FOR EACH ROW
EXECUTE FUNCTION fn_check_assignment_delete();

-- 2. Нельзя назначать работу неактивному рабочему
CREATE OR REPLACE FUNCTION fn_check_assignment_active_worker()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.worker_id = OLD.worker_id THEN
        RETURN NEW;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM workers
        WHERE worker_id = NEW.worker_id
          AND is_active
    ) THEN
        RAISE EXCEPTION 'Нельзя поручить назначение неактивному рабочему %', NEW.worker_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_assignments_before_active_worker
BEFORE INSERT OR UPDATE ON assignments
FOR EACH ROW
EXECUTE FUNCTION fn_check_assignment_active_worker();

-- 3. Назначения можно создавать только для заказа в статусе «принят»
CREATE OR REPLACE FUNCTION fn_check_assignment_order_accepted()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.order_item_id = OLD.order_item_id THEN
        RETURN NEW;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM order_items oi
        JOIN orders o ON o.order_id = oi.order_id
        JOIN order_statuses os ON os.order_status_id = o.order_status_id
        WHERE oi.order_item_id = NEW.order_item_id
          AND os.name = 'принят'
    ) THEN
        RAISE EXCEPTION 'Назначение можно создать только для заказа в статусе «принят»';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_assignments_before_order_accepted
BEFORE INSERT OR UPDATE ON assignments
FOR EACH ROW
EXECUTE FUNCTION fn_check_assignment_order_accepted();

-- 4. Сумма назначений по позиции не больше количества в позиции
CREATE OR REPLACE FUNCTION fn_check_assignment_quantity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_item_quantity INTEGER;
    v_assigned_quantity BIGINT;
BEGIN
    SELECT oi.quantity
    INTO v_item_quantity
    FROM order_items oi
    WHERE oi.order_item_id = NEW.order_item_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Позиция заказа % не найдена', NEW.order_item_id;
    END IF;

    SELECT COALESCE(SUM(a.quantity), 0)
    INTO v_assigned_quantity
    FROM assignments a
    WHERE a.order_item_id = NEW.order_item_id
      AND a.assignment_id IS DISTINCT FROM NEW.assignment_id;

    IF v_assigned_quantity + NEW.quantity > v_item_quantity THEN
        RAISE EXCEPTION 'Сумма назначений по позиции % (%) превышает количество в позиции (%)',
            NEW.order_item_id, v_assigned_quantity + NEW.quantity, v_item_quantity;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_assignments_before_quantity
BEFORE INSERT OR UPDATE ON assignments
FOR EACH ROW
EXECUTE FUNCTION fn_check_assignment_quantity();

-- 5. Нельзя уменьшить количество позиции ниже назначенной суммы
CREATE OR REPLACE FUNCTION fn_check_order_item_quantity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_assigned_quantity BIGINT;
BEGIN
    SELECT COALESCE(SUM(a.quantity), 0)
    INTO v_assigned_quantity
    FROM assignments a
    WHERE a.order_item_id = NEW.order_item_id;

    IF NEW.quantity < v_assigned_quantity THEN
        RAISE EXCEPTION 'Нельзя уменьшить количество позиции % ниже назначенной суммы (%)',
            NEW.order_item_id, v_assigned_quantity;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_order_items_before_quantity
BEFORE UPDATE OF quantity ON order_items
FOR EACH ROW
EXECUTE FUNCTION fn_check_order_item_quantity();

-- 6. Заказ может принадлежать только пользователю с ролью «клиент»
CREATE OR REPLACE FUNCTION fn_check_order_client_role()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM users u
        JOIN roles r ON r.role_id = u.role_id
        WHERE u.user_id = NEW.client_id
          AND r.name = 'клиент'
    ) THEN
        RAISE EXCEPTION 'Заказ может принадлежать только пользователю с ролью «клиент»';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_orders_before_client_role
BEFORE INSERT OR UPDATE ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_check_order_client_role();

-- 7. Отмена заказа
CREATE OR REPLACE FUNCTION fn_check_order_cancel()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_new_status TEXT;
    v_old_status TEXT;
BEGIN
    IF NEW.order_status_id = OLD.order_status_id THEN
        RETURN NEW;
    END IF;

    SELECT name INTO v_new_status
    FROM order_statuses
    WHERE order_status_id = NEW.order_status_id;

    IF v_new_status <> 'отменён' THEN
        RETURN NEW;
    END IF;

    SELECT name INTO v_old_status
    FROM order_statuses
    WHERE order_status_id = OLD.order_status_id;

    IF v_old_status NOT IN ('новый', 'принят') THEN
        RAISE EXCEPTION 'Заказ можно отменить только в статусе «новый» или «принят»';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM order_items oi
        JOIN assignments a ON a.order_item_id = oi.order_item_id
        WHERE oi.order_id = NEW.order_id
    ) THEN
        RAISE EXCEPTION 'Нельзя отменить заказ %: по нему уже есть назначения', NEW.order_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_orders_before_cancel
BEFORE UPDATE OF order_status_id ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_check_order_cancel();

-- 8. Принятие заказа с проверкой желаемой даты
CREATE OR REPLACE FUNCTION fn_check_order_acceptance()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_new_status TEXT;
    v_planned_date DATE;
BEGIN
    IF NEW.order_status_id = OLD.order_status_id THEN
        RETURN NEW;
    END IF;

    SELECT name INTO v_new_status
    FROM order_statuses
    WHERE order_status_id = NEW.order_status_id;

    IF v_new_status <> 'принят' THEN
        RETURN NEW;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM order_items
        WHERE order_id = NEW.order_id
    ) THEN
        RAISE EXCEPTION 'Нельзя принять заказ %: в нём нет ни одной позиции', NEW.order_id;
    END IF;

    v_planned_date := fn_planned_date(NEW.order_id);

    IF NEW.desired_date < v_planned_date THEN
        RAISE EXCEPTION 'Нельзя принять заказ %: желаемая дата % раньше плановой %. Ближайшая возможная дата: %',
            NEW.order_id, NEW.desired_date, v_planned_date, v_planned_date;
    END IF;

    NEW.planned_date := v_planned_date;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_orders_before_accept
BEFORE UPDATE OF order_status_id ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_check_order_acceptance();

-- 9. Переход заказа в статус «готов»
CREATE OR REPLACE FUNCTION fn_check_order_readiness()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_new_status TEXT;
BEGIN
    IF NEW.order_status_id = OLD.order_status_id THEN
        RETURN NEW;
    END IF;

    SELECT name INTO v_new_status
    FROM order_statuses
    WHERE order_status_id = NEW.order_status_id;

    IF v_new_status <> 'готов' THEN
        RETURN NEW;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM order_items
        WHERE order_id = NEW.order_id
    ) THEN
        RAISE EXCEPTION 'Нельзя перевести заказ % в статус «готов»: в нём нет ни одной позиции', NEW.order_id;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM order_items oi
        LEFT JOIN assignments a ON a.order_item_id = oi.order_item_id
        WHERE oi.order_id = NEW.order_id
        GROUP BY oi.order_item_id, oi.quantity
        HAVING COALESCE(SUM(a.quantity), 0) <> oi.quantity
    ) THEN
        RAISE EXCEPTION 'Нельзя перевести заказ % в статус «готов»: не все позиции полностью назначены', NEW.order_id;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM assignments a
        JOIN order_items oi ON oi.order_item_id = a.order_item_id
        JOIN assignment_statuses ast ON ast.assignment_status_id = a.assignment_status_id
        WHERE oi.order_id = NEW.order_id
          AND ast.name <> 'подтверждено'
    ) THEN
        RAISE EXCEPTION 'Нельзя перевести заказ % в статус «готов»: не все назначения подтверждены', NEW.order_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_orders_before_ready
BEFORE UPDATE OF order_status_id ON orders
FOR EACH ROW
EXECUTE FUNCTION fn_check_order_readiness();

-- 10. Аудит изменений назначений
CREATE OR REPLACE FUNCTION fn_audit_assignments()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO audit_log (assignment_id, operation, old_data, new_data)
    VALUES (
        CASE WHEN TG_OP = 'DELETE' THEN OLD.assignment_id ELSE NEW.assignment_id END,
        TG_OP,
        CASE WHEN TG_OP = 'INSERT' THEN NULL ELSE to_jsonb(OLD) END,
        CASE WHEN TG_OP = 'DELETE' THEN NULL ELSE to_jsonb(NEW) END
    );

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$;

CREATE TRIGGER trg_assignments_audit
AFTER INSERT OR UPDATE OR DELETE ON assignments
FOR EACH ROW
EXECUTE FUNCTION fn_audit_assignments();
