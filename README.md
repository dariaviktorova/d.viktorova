# Прогнозирование краткосрочных всплесков волатильности по данным Binance

В базе d.viktorova хранятся данные о торгах и прогнозы двух моделей на следующие 15 минут.

## Запуск

Нужен PostgreSQL 19. Из папки проекта выполните команду

```powershell
psql -X -U postgres -v ON_ERROR_STOP=1 -d postgres -f d.viktorova.sql
```

При загрузке дампа существующая база d.viktorova будет удалена и создана заново.

Для подключения:

```powershell
psql -X -U postgres -d d.viktorova
```

Для выполнения запроса из psql, например:

```sql
\i queries/01_easy.sql
```

## Файлы

- `d.viktorova.sql` — дамп базы с данными.
- `db/schema.sql` — таблицы, ограничения, индексы и представление.
- `db/seed.sql` — данные для таблиц.
- `queries/` — простые запросы 01–04, средние 05–07 и сложные 08–10.
- `docs/er.mmd` — схема базы.
- `docs/d.viktorova.pdf` — отчёт.
