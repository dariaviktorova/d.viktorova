# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Запуск

```bash
make db
make check
make dump
```

Без Docker:

```bash
psql -v ON_ERROR_STOP=1 -f d.viktorova.sql postgres
```

## Структура репозитория

- `Makefile`: команды запуска
- `docker-compose.yml`: настройки PostgreSQL
- `db/`: создание и заполнение базы
- `queries/`: SQL-запросы
- `docs/er.mmd`: ER-диаграмма
- `docs/d.viktorova.pdf`: отчёт
- `tests/`: проверки
- `download_data.py`: скачивание данных
- `prepare_data.py`: подготовка данных
- `train.py`: обучение моделей
- `requirements.txt`: зависимости Python
- `d.viktorova.sql`: дамп базы данных