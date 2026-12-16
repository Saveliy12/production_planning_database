-- trg_assignments_before_delete positive
BEGIN;
DO $$
DECLARE
    v_assignment_id INTEGER;
BEGIN
    SELECT a.assignment_id INTO v_assignment_id
    FROM assignments a
    JOIN assignment_statuses ast ON ast.assignment_status_id = a.assignment_status_id
    WHERE ast.name = 'назначено'
    LIMIT 1;

    DELETE FROM assignments WHERE assignment_id = v_assignment_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: assignment not deleted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_delete positive';
END;
$$;
ROLLBACK;

-- trg_assignments_before_delete negative
BEGIN;
DO $$
DECLARE
    v_assignment_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT a.assignment_id INTO v_assignment_id
    FROM assignments a
    JOIN assignment_statuses ast ON ast.assignment_status_id = a.assignment_status_id
    WHERE ast.name = 'выполняется'
    LIMIT 1;

    BEGIN
        DELETE FROM assignments WHERE assignment_id = v_assignment_id;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: started assignment deleted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_delete negative';
END;
$$;
ROLLBACK;

-- trg_assignments_before_active_worker positive
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 12
    ORDER BY oi.order_item_id
    LIMIT 1;

    INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
    VALUES (
        v_order_item_id,
        1,
        1,
        (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
    );
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: assignment not inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_active_worker positive';
END;
$$;
ROLLBACK;

-- trg_assignments_before_active_worker negative
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 12
    ORDER BY oi.order_item_id
    LIMIT 1;

    BEGIN
        INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
        VALUES (
            v_order_item_id,
            29,
            1,
            (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
        );
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: assignment to inactive worker inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_active_worker negative';
END;
$$;
ROLLBACK;

-- trg_assignments_before_order_accepted positive
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 12
    ORDER BY oi.order_item_id
    LIMIT 1;

    INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
    VALUES (
        v_order_item_id,
        1,
        1,
        (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
    );
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: assignment not inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_order_accepted positive';
END;
$$;
ROLLBACK;

-- trg_assignments_before_order_accepted negative
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 1
    ORDER BY oi.order_item_id
    LIMIT 1;

    BEGIN
        INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
        VALUES (
            v_order_item_id,
            1,
            1,
            (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
        );
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: assignment for non-accepted order inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_order_accepted negative';
END;
$$;
ROLLBACK;

-- trg_assignments_before_quantity positive
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 12
    ORDER BY oi.order_item_id
    LIMIT 1;

    INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
    VALUES (
        v_order_item_id,
        1,
        1,
        (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
    );
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: assignment not inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_quantity positive';
END;
$$;
ROLLBACK;

-- trg_assignments_before_quantity negative
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    JOIN assignments a ON a.order_item_id = oi.order_item_id
    WHERE oi.order_id = 11
    GROUP BY oi.order_item_id, oi.quantity
    HAVING SUM(a.quantity) = oi.quantity
    ORDER BY oi.order_item_id
    LIMIT 1;

    BEGIN
        INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
        VALUES (
            v_order_item_id,
            1,
            1,
            (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
        );
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: assignment quantity exceeded';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_before_quantity negative';
END;
$$;
ROLLBACK;

-- trg_order_items_before_quantity positive
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 12
    ORDER BY oi.order_item_id
    LIMIT 1;

    UPDATE order_items
    SET quantity = quantity + 1
    WHERE order_item_id = v_order_item_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: order item not updated';
    END IF;
    RAISE NOTICE 'PASS: trg_order_items_before_quantity positive';
END;
$$;
ROLLBACK;

-- trg_order_items_before_quantity negative
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 41
    ORDER BY oi.order_item_id
    LIMIT 1;

    BEGIN
        UPDATE order_items
        SET quantity = quantity - 1
        WHERE order_item_id = v_order_item_id;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: order item quantity decreased below assigned';
    END IF;
    RAISE NOTICE 'PASS: trg_order_items_before_quantity negative';
END;
$$;
ROLLBACK;

-- trg_orders_before_client_role positive
BEGIN;
DO $$
BEGIN
    INSERT INTO orders (client_id, order_status_id, desired_date)
    VALUES (
        4,
        (SELECT order_status_id FROM order_statuses WHERE name = 'новый'),
        '2027-01-01'
    );
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: order not inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_client_role positive';
END;
$$;
ROLLBACK;

-- trg_orders_before_client_role negative
BEGIN;
DO $$
DECLARE
    v_failed BOOLEAN := FALSE;
BEGIN
    BEGIN
        INSERT INTO orders (client_id, order_status_id, desired_date)
        VALUES (
            2,
            (SELECT order_status_id FROM order_statuses WHERE name = 'новый'),
            '2027-01-01'
        );
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: order for non-client inserted';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_client_role negative';
END;
$$;
ROLLBACK;

-- trg_orders_before_cancel positive
BEGIN;
DO $$
DECLARE
    v_cancel_status_id INTEGER;
BEGIN
    SELECT order_status_id INTO v_cancel_status_id
    FROM order_statuses
    WHERE name = 'отменён';

    UPDATE orders
    SET order_status_id = v_cancel_status_id
    WHERE order_id = 1;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: order not cancelled';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_cancel positive';
END;
$$;
ROLLBACK;

-- trg_orders_before_cancel negative
BEGIN;
DO $$
DECLARE
    v_cancel_status_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT order_status_id INTO v_cancel_status_id
    FROM order_statuses
    WHERE name = 'отменён';

    BEGIN
        UPDATE orders
        SET order_status_id = v_cancel_status_id
        WHERE order_id = 11;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: order with assignments cancelled';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_cancel negative';
END;
$$;
ROLLBACK;

-- trg_orders_before_accept positive
BEGIN;
DO $$
DECLARE
    v_accept_status_id INTEGER;
    v_planned_date DATE;
BEGIN
    SELECT order_status_id INTO v_accept_status_id
    FROM order_statuses
    WHERE name = 'принят';

    v_planned_date := fn_planned_date(1);

    UPDATE orders
    SET desired_date = v_planned_date
    WHERE order_id = 1;

    UPDATE orders
    SET order_status_id = v_accept_status_id
    WHERE order_id = 1;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: order not accepted';
    END IF;

    IF (SELECT planned_date FROM orders WHERE order_id = 1) IS NULL THEN
        RAISE EXCEPTION 'FAIL: planned_date not set';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_accept positive';
END;
$$;
ROLLBACK;

-- trg_orders_before_accept negative
BEGIN;
DO $$
DECLARE
    v_accept_status_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT order_status_id INTO v_accept_status_id
    FROM order_statuses
    WHERE name = 'принят';

    UPDATE orders
    SET desired_date = fn_planned_date(1) - 1
    WHERE order_id = 1;

    BEGIN
        UPDATE orders
        SET order_status_id = v_accept_status_id
        WHERE order_id = 1;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: order accepted with early desired_date';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_accept negative';
END;
$$;
ROLLBACK;

-- trg_orders_before_ready positive
BEGIN;
DO $$
DECLARE
    v_accept_status_id INTEGER;
    v_ready_status_id INTEGER;
BEGIN
    SELECT order_status_id INTO v_accept_status_id
    FROM order_statuses
    WHERE name = 'принят';

    SELECT order_status_id INTO v_ready_status_id
    FROM order_statuses
    WHERE name = 'готов';

    UPDATE orders
    SET desired_date = fn_planned_date(41)
    WHERE order_id = 41;

    UPDATE orders
    SET order_status_id = v_accept_status_id
    WHERE order_id = 41;

    UPDATE orders
    SET order_status_id = v_ready_status_id
    WHERE order_id = 41;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: order not moved to ready';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_ready positive';
END;
$$;
ROLLBACK;

-- trg_orders_before_ready negative
BEGIN;
DO $$
DECLARE
    v_ready_status_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT order_status_id INTO v_ready_status_id
    FROM order_statuses
    WHERE name = 'готов';

    BEGIN
        UPDATE orders
        SET order_status_id = v_ready_status_id
        WHERE order_id = 12;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: order without assignments moved to ready';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_ready negative';
END;
$$;
ROLLBACK;

-- trg_orders_before_ready negative
BEGIN;
DO $$
DECLARE
    v_ready_status_id INTEGER;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT order_status_id INTO v_ready_status_id
    FROM order_statuses
    WHERE name = 'готов';

    BEGIN
        UPDATE orders
        SET order_status_id = v_ready_status_id
        WHERE order_id = 11;
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: order with unconfirmed assignments moved to ready';
    END IF;
    RAISE NOTICE 'PASS: trg_orders_before_ready negative';
END;
$$;
ROLLBACK;

-- trg_assignments_audit positive
BEGIN;
DO $$
DECLARE
    v_assignment_id INTEGER;
    v_old_status_id INTEGER;
    v_new_status_id INTEGER;
    v_before BIGINT;
    v_after BIGINT;
    v_operation VARCHAR(10);
    v_old_data JSONB;
    v_new_data JSONB;
BEGIN
    SELECT a.assignment_id, a.assignment_status_id
    INTO v_assignment_id, v_old_status_id
    FROM assignments a
    JOIN assignment_statuses ast ON ast.assignment_status_id = a.assignment_status_id
    WHERE ast.name = 'назначено'
    LIMIT 1;

    SELECT assignment_status_id INTO v_new_status_id
    FROM assignment_statuses
    WHERE name = 'выполняется';

    SELECT count(*) INTO v_before FROM audit_log;

    UPDATE assignments
    SET assignment_status_id = v_new_status_id
    WHERE assignment_id = v_assignment_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL: assignment not updated';
    END IF;

    SELECT count(*) INTO v_after FROM audit_log;
    IF v_after <> v_before + 1 THEN
        RAISE EXCEPTION 'FAIL: audit row not inserted';
    END IF;

    SELECT operation, old_data, new_data
    INTO v_operation, v_old_data, v_new_data
    FROM audit_log
    WHERE assignment_id = v_assignment_id
    ORDER BY audit_id DESC
    LIMIT 1;

    IF v_operation <> 'UPDATE'
       OR v_old_data IS NULL
       OR v_new_data IS NULL
       OR (v_old_data->>'assignment_status_id')::INTEGER <> v_old_status_id
       OR (v_new_data->>'assignment_status_id')::INTEGER <> v_new_status_id THEN
        RAISE EXCEPTION 'FAIL: audit row is incorrect';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_audit positive';
END;
$$;
ROLLBACK;

-- trg_assignments_audit negative
BEGIN;
DO $$
DECLARE
    v_order_item_id INTEGER;
    v_before BIGINT;
    v_after BIGINT;
    v_failed BOOLEAN := FALSE;
BEGIN
    SELECT oi.order_item_id INTO v_order_item_id
    FROM order_items oi
    WHERE oi.order_id = 12
    ORDER BY oi.order_item_id
    LIMIT 1;

    SELECT count(*) INTO v_before FROM audit_log;

    BEGIN
        INSERT INTO assignments (order_item_id, worker_id, quantity, assignment_status_id)
        VALUES (
            v_order_item_id,
            29,
            1,
            (SELECT assignment_status_id FROM assignment_statuses WHERE name = 'назначено')
        );
    EXCEPTION WHEN OTHERS THEN
        v_failed := TRUE;
    END;

    IF NOT v_failed THEN
        RAISE EXCEPTION 'FAIL: blocked assignment was inserted';
    END IF;

    SELECT count(*) INTO v_after FROM audit_log;
    IF v_after <> v_before THEN
        RAISE EXCEPTION 'FAIL: audit row inserted for blocked operation';
    END IF;
    RAISE NOTICE 'PASS: trg_assignments_audit negative';
END;
$$;
ROLLBACK;
