# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Запуск

Нужны PostgreSQL 19 и psql. Откройте PowerShell в папке проекта. Первая команда удаляет базу `d.viktorova`, если она есть, и восстанавливает её из дампа. Для входа в готовую базу выполните только вторую команду.

```powershell
psql -X -U postgres -v ON_ERROR_STOP=1 -d postgres -f d.viktorova.sql
psql -X -U postgres -d d.viktorova
```

В psql команда `\dt` показывает таблицы, `\i queries/01_easy.sql` выполняет первый запрос, `\q` завершает сеанс.

В Linux или WSL с GNU Make можно выполнить `make db` для восстановления и `make check` для запуска всех запросов. Команда `make dump` заменяет дамп данными из текущей базы со структурой из `db/schema.sql`.

## Файлы

- `d.viktorova.sql` — дамп с данными.
- `db/schema.sql` — схема, `db/seed.sql` — исходные данные, `db/export.sql` — выгрузка данных.
- `queries/` — четыре простых, три средних и три сложных запроса.
- `docs/er.mmd` — ER-диаграмма, `docs/d.viktorova.pdf` — отчёт.
