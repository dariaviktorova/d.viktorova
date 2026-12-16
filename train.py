import csv
import numpy as np
from pathlib import Path
from datetime import datetime, timedelta

from sklearn.linear_model import LogisticRegression
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import make_pipeline


DATA_DIR = Path(__file__).resolve().parent / "data"


def fit_model(fields, train, test, y_train):
    X_train = [[float(row[field]) for field in fields] for row in train]
    X_test = [[float(row[field]) for field in fields] for row in test]

    model = make_pipeline(
        StandardScaler(),
        LogisticRegression(max_iter=1000)
    )

    model.fit(X_train, y_train)
    #во втором столбце стоит вероятность всплеска
    probabilities = model.predict_proba(X_test)[:, 1]

    return model, probabilities


def split_data(rows, train_start, train_end, test_start, test_end):
    train = []
    test = []

    for row in rows:
        time = datetime.fromisoformat(row["open_at"])

        if train_start <= time < train_end:
            train.append(row)
        elif test_start <= time < test_end:
            test.append(row)

    return train, test


#пересчитываю коэффициенты модели в исходных единицах измерения
def get_parameters(model, fields):
    scaler = model.named_steps["standardscaler"]
    regression = model.named_steps["logisticregression"]

    coefficients = regression.coef_[0] / scaler.scale_
    intercept = regression.intercept_[0] - np.sum(
        coefficients * scaler.mean_
    )

    return [("intercept", intercept)] + list(zip(fields, coefficients))


def write_csv(name, header, rows):
    with (DATA_DIR / name).open("w", encoding="utf-8", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(header)
        writer.writerows(rows)


with (DATA_DIR / "features.csv").open(encoding="utf-8") as file:
    rows = list(csv.DictReader(file))

#для A беру только изменения цены, для B добавляю объём и число сделок
fields_a = ["log_return", "past_volatility"]
fields_b = fields_a + ["volume_15", "trades_15"]

start = datetime.fromisoformat("2024-07-01T00:00:00+00:00")

periods = []
runs = []
parameters = []
predictions = []

#всего 10 периодов, сдвиг на неделю
for i in range(10):
    period = i + 1

    train_start = start + timedelta(days=7 * i)
    test_start = train_start + timedelta(days=21)
    test_end = test_start + timedelta(days=7)
    #исключаю 15 минут, чтобы в обучение не попали цены из недели проверки
    train_end = test_start - timedelta(minutes=15)

    train, test = split_data(rows, train_start, train_end, test_start, test_end)

    #порог всплеска считаю по данным за период обучения
    train_volatility = [float(row["future_volatility"]) for row in train]
    threshold = np.quantile(train_volatility, 0.95)

    #1 — всплеск, 0 — обычная минута
    y_train = [int(value > threshold) for value in train_volatility]

    #правая граница в период не входит
    train_range = f"[{train_start.isoformat()},{train_end.isoformat()})"
    test_range = f"[{test_start.isoformat()},{test_end.isoformat()})"

    periods.append([period, train_range, test_range, threshold])

    for variant, fields in [("A", fields_a), ("B", fields_b)]:
        model, probabilities = fit_model(fields, train, test, y_train)
        runs.append([period, variant])

        for name, coefficient in get_parameters(model, fields):
            parameters.append([period, variant, name, coefficient])

        for row, probability in zip(test, probabilities):
            predictions.append([period, variant, row["open_at"], probability])


write_csv("evaluation_period.csv", [
    "period", "train_period", "test_period", "spike_threshold"
], periods)

write_csv("model_run.csv", [
    "period", "variant"
], runs)

write_csv("model_parameter.csv", [
    "period", "variant", "parameter_name", "coefficient"
], parameters)

write_csv("prediction.csv", [
    "period", "variant", "open_at", "probability"
], predictions)
