# Прогнозирование краткосрочных всплесков волатильности по данным Binance

В базе хранятся минутные данные о торгах BTCUSDT за июль–сентябрь 2024 года и прогнозы двух моделей. По ним можно проверить, помогает ли информация об объёме торгов и числе сделок предсказать резкие колебания цены в следующие 15 минут.

## Запуск

Для работы необходимы `PostgreSQL` и `psql`. Загрузка дампа удалит существующую базу данных d.viktorova и создаст её заново.

```powershell
psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -f d.viktorova.sql
```

При наличии GNU Make для загрузки достаточно выполнить:

```powershell
make db
```

## Файлы

```text
d.viktorova/
├── README.md          # описание и запуск
├── Makefile           # make db
├── db/
│   ├── schema.sql
│   └── seed.sql
├── queries/
│   ├── 01_easy.sql
│   ├── 02_easy.sql
│   ├── 03_easy.sql
│   ├── 04_easy.sql
│   ├── 05_medium.sql
│   ├── 06_medium.sql
│   ├── 07_medium.sql
│   ├── 08_hard.sql
│   ├── 09_hard.sql
│   └── 10_hard.sql
├── docs/
│   ├── er.mmd
│   └── d.viktorova.pdf
└── d.viktorova.sql   # итоговый дамп
```
