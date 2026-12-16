import csv
import numpy as np
from pathlib import Path
from datetime import datetime, timedelta

from sklearn.linear_model import LogisticRegression
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import make_pipeline
from scipy.special import expit


DATA_DIR = Path(__file__).resolve().parent / "data"


#обучаю модель на выбранных столбцах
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


#разделяю данные по времени
def split_data(rows, train_start, test_start, test_end):
    train = []
    test = []

    for row in rows:
        time = datetime.fromisoformat(row["open_at"])

        #оставляю 15 минут до проверки, чтобы при обучении не заглядывать в следующую неделю
        if train_start <= time < test_start - timedelta(minutes=15):
            train.append(row)

        elif test_start <= time < test_end:
            test.append(row)

    return train, test


#пересчитываю коэффициенты модели в исходных единицах измерения
def get_parameters(model, fields, test, probabilities):
    scaler = model.named_steps["standardscaler"]
    regression = model.named_steps["logisticregression"]

    coefficients = regression.coef_[0] / scaler.scale_
    intercept = regression.intercept_[0] - np.sum(
        coefficients * scaler.mean_
    )

    #проверяю, что после пересчёта прогнозы остались теми же
    X_test = [[float(row[field]) for field in fields] for row in test]
    restored = expit(np.dot(X_test, coefficients) + intercept)

    if not np.allclose(restored, probabilities, atol=1e-8, rtol=0):
        raise ValueError("Probability mismatch")

    return list(zip(
        ["intercept"] + fields,
        [intercept] + list(coefficients)
    ))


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
    train_end = test_start - timedelta(minutes=15)

    train, test = split_data(rows, train_start, test_start, test_end)

    if not train or not test:
        raise ValueError("Empty sample")

    #порог всплеска считаю по данным за период обучения
    train_volatility = [float(row["future_volatility"]) for row in train]
    threshold = np.quantile(train_volatility, 0.95)

    #если порог превышен, ставлю 1, иначе 0
    y_train = [int(float(row["future_volatility"]) > threshold) for row in train]
    if len(set(y_train)) != 2:
        raise ValueError("Both classes are required")

    model_a, probabilities_a = fit_model(fields_a, train, test, y_train)
    model_b, probabilities_b = fit_model(fields_b, train, test, y_train)

    #правая граница в период не входит
    train_range = f"[{train_start.isoformat()},{train_end.isoformat()})"
    test_range = f"[{test_start.isoformat()},{test_end.isoformat()})"

    periods.append([period, train_range, test_range, threshold])

    models = [
        ("A", model_a, fields_a, probabilities_a),
        ("B", model_b, fields_b, probabilities_b)
    ]

    for variant, model, fields, probabilities in models:
        runs.append([period, variant])

        #сохраняю коэффициенты модели
        for name, coefficient in get_parameters(
            model, fields, test, probabilities
        ):
            parameters.append([period, variant, name, coefficient])

        for row, probability in zip(test, probabilities):
            predictions.append([
                period, variant, row["open_at"], probability
            ])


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
