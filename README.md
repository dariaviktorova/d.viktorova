# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Запуск

Нужен PostgreSQL 19. Из папки проекта:

```powershell
psql -X -U postgres -v ON_ERROR_STOP=1 -d postgres -f d.viktorova.sql
psql -X -U postgres -d d.viktorova
```

Первая команда восстанавливает базу из дампа (существующая база d.viktorova удаляется), вторая подключает к ней.

## Файлы

- `d.viktorova.sql` — дамп базы с данными.
- `db/schema.sql` — структура базы.
- `db/seed.sql` — данные.
- `queries/` — 10 запросов: 01–04 простые, 05–07 средние, 08–10 сложные.
- `docs/er.mmd` — ER-диаграмма.
- `docs/d.viktorova.pdf` — отчёт.
