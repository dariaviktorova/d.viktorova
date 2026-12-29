# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Быстрый старт

Для загрузки нужны запущенный сервер PostgreSQL и утилита `psql`. Проект проверен на PostgreSQL 19.0. Выполняйте команды из папки проекта.

Если база `d.viktorova` уже есть, пропустите загрузку. Дамп удаляет одноимённую базу и создаёт её заново.

```sh
psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -f d.viktorova.sql
```

При наличии GNU Make ту же команду выполняет `make db`.

Пример запуска первого запроса

```sh
psql -X -U postgres -d d.viktorova -f queries/01_easy.sql
```

## Состав

- `d.viktorova.sql` — дамп базы с данными.
- `db/schema.sql`, `db/seed.sql` — схема и данные.
- `queries/` — четыре простых, три средних и три сложных запроса.
- `docs/er.mmd`, `docs/d.viktorova.pdf` — ER-диаграмма и отчёт.
