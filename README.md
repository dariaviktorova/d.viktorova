# Прогнозирование краткосрочных всплесков волатильности по данным Binance

## Запуск

В Linux или WSL нужны Docker с Compose и GNU Make. В каталоге `d.viktorova` выполните команду запуска.

```sh
make db
```

Команда запускает PostgreSQL 17 и восстанавливает базу `d.viktorova` из дампа. Если в контейнере уже есть база с этим именем, команда заменит её.

- `make check` — выполнить десять запросов по порядку.
- `make dump` — записать текущую базу в `d.viktorova.sql` поверх прежнего дампа.

Данные и прогнозы уже есть в дампе. Для повторного расчёта прогнозов нужны Python 3.14 и три библиотеки. Установите их в виртуальном окружении.

```sh
python -m pip install numpy==2.5.5 scikit-learn==1.9.1 scipy==1.18.1
```

## Файлы

- [d.viktorova.sql](d.viktorova.sql) — дамп базы с данными.
- [db/schema.sql](db/schema.sql) — таблицы, ограничения, индексы и представление.
- [db/seed.sql](db/seed.sql) — загрузка данных о торгах и выгрузка данных для обучения.
- [db/import_predictions.sql](db/import_predictions.sql) — загрузка периодов, запусков моделей, коэффициентов и прогнозов.
- [queries/](queries/) — запросы 01–04 простые, 05–07 средние, 08–10 сложные.
- [docs/er.mmd](docs/er.mmd) — схема базы.
- [docs/d.viktorova.pdf](docs/d.viktorova.pdf) — отчёт.
- [download_data.py](download_data.py) — загрузка суточных архивов Binance.
- [prepare_data.py](prepare_data.py) — проверка архивов и запись данных в CSV.
- [train.py](train.py) — обучение двух моделей и расчёт вероятностей всплеска.
