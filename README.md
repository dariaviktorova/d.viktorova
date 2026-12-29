# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Быстрый старт

PostgreSQL 19, pgAdmin 4.

Если база `d.viktorova` уже загружена, перейдите к шагу 3. Повторная загрузка дампа удалит её и создаст заново.

1. В pgAdmin выберите базу `postgres` и откройте **Tools → PSQL Tool**.
2. Выполните команды ниже. Вместо `C:/d.viktorova` укажите папку с дампом.

```text
\set ON_ERROR_STOP on
\i 'C:/d.viktorova/d.viktorova.sql'
```

3. Обновите список **Databases**. Выберите `d.viktorova`, откройте **Tools → Query Tool** и загрузите файл из `queries`. Нажмите **F5**. Результат появится в **Data Output**.

Для загрузки из терминала в папке проекта выполните `make db` или ту же команду напрямую.

```powershell
psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -f d.viktorova.sql
```

## Состав

- `d.viktorova.sql` — дамп базы с данными.
- `db/schema.sql`, `db/seed.sql` — схема и данные.
- `queries/` — четыре простых, три средних и три сложных запроса.
- `docs/er.mmd`, `docs/d.viktorova.pdf` — ER-диаграмма и отчёт.
