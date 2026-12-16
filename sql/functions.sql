CREATE OR REPLACE FUNCTION fn_order_labor_hours(p_order_id INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(oi.quantity * p.labor_hours), 0)
    INTO v_total
    FROM order_items oi
    JOIN parts p ON p.part_id = oi.part_id
    WHERE oi.order_id = p_order_id;

    RETURN v_total;
END;
$$;
	
CREATE OR REPLACE FUNCTION fn_planned_date(p_order_id INTEGER)
RETURNS DATE
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacity NUMERIC;
    v_order_hours NUMERIC;
    v_queue_hours NUMERIC;
BEGIN
    SELECT SUM(power)
    INTO v_capacity
    FROM workers
    WHERE is_active;

    IF v_capacity IS NULL OR v_capacity = 0 THEN
        RAISE EXCEPTION 'Нет активных рабочих: невозможно рассчитать плановую дату';
    END IF;

    v_order_hours := fn_order_labor_hours(p_order_id);

    SELECT COALESCE(SUM(oi.quantity * p.labor_hours), 0)
    INTO v_queue_hours
    FROM orders o
    JOIN order_statuses os ON os.order_status_id = o.order_status_id
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN parts p ON p.part_id = oi.part_id
    WHERE os.name = 'принят' AND o.order_id <> p_order_id;

    RETURN current_date + ceil((v_queue_hours + v_order_hours) / v_capacity)::int;
END;
$$;
	
CREATE OR REPLACE FUNCTION fn_orders_report(p_from_date DATE, p_to_date DATE)
RETURNS TABLE (
    order_id INTEGER,
    client_name TEXT,
    status_name VARCHAR(50),
    desired_date DATE,
    planned_date DATE,
    item_count BIGINT,
    total_cost NUMERIC,
    labor_hours NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        o.order_id,
        concat_ws(' ', u.last_name, u.first_name, u.middle_name) AS client_name,
        os.name AS status_name,
        o.desired_date,
        o.planned_date,
        COUNT(oi.order_item_id) AS item_count,
        COALESCE(SUM(oi.quantity * oi.price), 0) AS total_cost,
        fn_order_labor_hours(o.order_id) AS labor_hours
    FROM orders o
    JOIN users u ON u.user_id = o.client_id
    JOIN order_statuses os ON os.order_status_id = o.order_status_id
    LEFT JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.created_at::date BETWEEN p_from_date AND p_to_date
    GROUP BY o.order_id, u.user_id, os.order_status_id
    ORDER BY o.order_id;
END;
$$;

CREATE OR REPLACE FUNCTION fn_confirm_assignment(p_assignment_id INTEGER, p_manager_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
	UPDATE assignments a
	SET assignment_status_id = (
		SELECT assignment_status_id
		FROM assignment_statuses
		WHERE name = 'подтверждено'
        ),
        confirmed_by = p_manager_id,
        confirmed_at = now()
	WHERE a.assignment_id = p_assignment_id
		AND a.confirmed_by IS NULL
		AND a.assignment_status_id = (
			SELECT assignment_status_id
			FROM assignment_statuses
			WHERE name = 'выполнено'
      	)
		AND EXISTS (
			SELECT 1
			FROM users u
			JOIN roles r ON r.role_id = u.role_id
			WHERE u.user_id = p_manager_id
				AND r.name = 'менеджер'
      );

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Не удалось подтвердить назначение %: проверьте менеджера, статус «выполнено» и отсутствие подтверждения', p_assignment_id;
	END IF;

	RETURN TRUE;
END;
$$;
