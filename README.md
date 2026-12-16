# Планирование производственных заказов

Учебный проект по дисциплине «Базы данных». PostgreSQL.

## Файлы

- `schema.sql` — создание базы данных и таблиц.
- `data.sql` — заполнение базы тестовыми данными.
- `functions.sql` — пользовательские функции.
- `triggers.sql` — триггеры и аудит изменений.
- `queries.sql` — 15 запросов.
- `tests.sql` — тесты триггеров.
- `Реализация.md` — описание предметной области, правил, сценариев и нормализации.
- `ER-diagram.png` — ER-диаграмма.

## Порядок запуска

```bash
psql -d postgres -f schema.sql
psql -d production_planning -f data.sql
psql -d production_planning -f functions.sql
psql -d production_planning -f triggers.sql
psql -d production_planning -f queries.sql
psql -d production_planning -f tests.sql
```
