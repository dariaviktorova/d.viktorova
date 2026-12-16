# Прогнозирование краткосрочных всплесков волатильности по данным Binance

В PostgreSQL хранятся данные BTCUSDT за июль–сентябрь 2024 года и вероятности всплеска на следующие 15 минут. Время указано в UTC. Вариант A использует только изменения цены. Вариант B дополнительно учитывает объём торгов и число сделок. В запросе 10 сравниваются ошибки обоих вариантов за каждую неделю.

## Запуск из дампа

Для запуска в Linux или WSL нужны Docker с Compose и GNU Make. Из папки с Makefile выполните команды по очереди.

```bash
make db
make check
```

Первая команда удаляет прежнюю базу `d.viktorova` в контейнере этого проекта и восстанавливает её из дампа. Вторая выполняет 10 запросов. Число строк по порядку — 10, 10, 10, 1, 31, 10, 10, 1, 2, 10. Установка Python для этого способа не нужна.

Для подключения к базе выполните в терминале

```bash
docker compose exec db psql -U postgres -d d.viktorova
```

В psql команда `\dt` показывает шесть таблиц, `\dv` — представление, `\d public.prediction` — столбцы, индексы и ограничения таблицы прогнозов. Выход — `\q`.

На отдельном сервере с PostgreSQL 19 и psql 19 загрузить дамп можно так. Существующая база с тем же именем будет удалена.

```bash
psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -f d.viktorova.sql
```

## Файлы

- [Схема таблиц и связей](docs/er.mmd).
- `d.viktorova.sql` — готовая база с данными.
- `db/schema.sql` — таблицы, ограничения, индексы и представление.
- `db/seed.sql` — загрузка данных из CSV и выгрузка показателей по минутам.
- `db/import_predictions.sql` — загрузка результатов обучения.
- `queries/` — четыре простых, три средних и три сложных запроса.

Для запуска первого запроса достаточно одной команды.

```bash
docker compose exec -T db psql -X -U postgres -d d.viktorova -v ON_ERROR_STOP=1 < queries/01_easy.sql
```

## Пересборка из архивов Binance

Этот способ нужен для повторного обучения. Выполняйте в **новой копии папки** в Bash с Python 3.14 и модулем venv. Если Ubuntu сообщает, что отсутствует ensurepip, для создания окружения нужен пакет `python3.14-venv`. Команды рассчитаны на пустую базу. Для отдельного контейнера задано имя проекта Compose. При повторении с нуля выберите свободное имя.

```bash
set -e
export COMPOSE_PROJECT_NAME=dv_rebuild
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python download_data.py
.venv/bin/python prepare_data.py
docker compose up -d --wait
docker compose exec -T db createdb -U postgres -T template0 -E UTF8 --locale=C d.viktorova
docker compose exec -T -w / db psql -qX -U postgres -v ON_ERROR_STOP=1 -d d.viktorova < db/schema.sql
docker compose exec -T -w / db psql -qX -U postgres -v ON_ERROR_STOP=1 -d d.viktorova < db/seed.sql
.venv/bin/python train.py
docker compose exec -T -w / db psql -qX -U postgres -v ON_ERROR_STOP=1 -d d.viktorova < db/import_predictions.sql
make check
```

`download_data.py` получает [суточные архивы Binance](https://data.binance.vision/?prefix=data/spot/daily/klines/BTCUSDT/1m/) и файлы SHA-256. При обрыве связи запустите скачивание повторно. Проверенные архивы сохраняются. `prepare_data.py` проверяет состав каждой минуты и создаёт два CSV. `train.py` обучает варианты A и B. Промежуточные файлы остаются в `data/`. При повторном обучении последние знаки вероятностей могут немного различаться в разных системах.

После пересборки команда `make dump` заменяет локальный дамп. Она берёт структуру из `db/schema.sql`, а данные и значения счётчиков — из активной базы проекта. Команда `docker compose stop` останавливает контейнер.
