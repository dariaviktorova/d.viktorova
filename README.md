# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Структура репозитория

- `db/` — создание и заполнение базы данных.
- `queries/` — десять SQL-запросов.
- `docs/` — ER-диаграмма и отчёт по курсовой работе.
- `tests/` — проверка данных и прогнозов.
- `download_data.py` — скачивание архивов Binance.
- `prepare_data.py` — подготовка данных.
- `train.py` — обучение и сравнение моделей.
- `requirements.txt` — библиотеки Python.
- `docker-compose.yml` — настройки PostgreSQL.
- `Makefile` — команды `make db`, `make check`, `make dump`.
- `d.viktorova.sql` — итоговый дамп базы данных.

## Запуск

Для запуска проекта необходимы Docker, Docker Compose и Make. База данных работает на PostgreSQL 19.

```bash
sudo make db
sudo make check
sudo make dump
```

Без Docker:

```bash
psql -v ON_ERROR_STOP=1 -f d.viktorova.sql postgres
```
