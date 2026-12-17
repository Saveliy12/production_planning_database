# Планирование производственных заказов

## Файлы

- `sql/schema.sql` - создание базы данных и таблиц
- `sql/data.sql` - заполнение базы тестовыми данными
- `sql/functions.sql` - пользовательские функции
- `sql/triggers.sql` - триггеры и аудит изменений
- `sql/queries.sql` - 15 запросов
- `sql/tests.sql` - тесты триггеров
- `docs/Реализация.md` - описание предметной области, правил, сценариев и нормализации
- `docs/ER-diagram.png` - ER-диаграмма
- `docs/report.pdf` - отчёт в PDF

## Порядок запуска

```bash
psql -d postgres -f sql/schema.sql
psql -d production_planning -f sql/data.sql
psql -d production_planning -f sql/functions.sql
psql -d production_planning -f sql/triggers.sql
psql -d production_planning -f sql/queries.sql
psql -d production_planning -f sql/tests.sql
```
