import csv
import hashlib
import io
import zipfile
from pathlib import Path

from datetime import datetime, timedelta, timezone
from decimal import Decimal, InvalidOperation


DATA_DIR = Path(__file__).resolve().parent / "data"
BASE_URL = "https://data.binance.vision/data/spot/daily/klines/BTCUSDT/1m/"


#проверка контрольной суммы и чтение архива
def read_archive(path):
    checksum = Path(str(path) + ".CHECKSUM")
    expected = checksum.read_text().split()[0].lower()
    actual = hashlib.sha256(path.read_bytes()).hexdigest()

    if expected != actual:
        raise ValueError(f"Checksum mismatch: {path.name}")

    with zipfile.ZipFile(path) as archive:
        content = archive.read(path.stem + ".csv").decode("utf-8")
        return list(csv.reader(io.StringIO(content)))


# оставляю только нужные для базы поля
def parse_row(row):
    if len(row) != 12:
        raise ValueError("Invalid number of fields")

    epoch = datetime(1970, 1, 1, tzinfo=timezone.utc)

    # время в милисекундах, Decimal чтобы не терять точность
    return {
        "open_at": epoch + timedelta(milliseconds=int(row[0])),
        "open_price": Decimal(row[1]),
        "close_price": Decimal(row[4]),
        "high_price": Decimal(row[2]),
        "low_price": Decimal(row[3]),
        "base_volume": Decimal(row[5]),
        "trade_count": int(row[8])
    }


def validate_record(record):
    low = record["low_price"]
    high = record["high_price"]

    # проверка на NaN и бесконечность
    for value in record.values():
        if isinstance(value, Decimal) and not value.is_finite():
            raise ValueError("Non-finite value")

    if low <= 0:
        raise ValueError("Invalid minimum price")

    if not low <= record["open_price"] <= high:
        raise ValueError("Invalid opening price")

    if not low <= record["close_price"] <= high:
        raise ValueError("Invalid closing price")

    # объем и количество сделок могут быть нулевыми
    if record["base_volume"] < 0:
        raise ValueError("Negative trading volume")

    if not 0 <= record["trade_count"] <= 2147483647:
        raise ValueError("Invalid trade count")


# за полные сутки должно быть 1440 разных минут по порядку
def validate_sequence(records, archive_date):
    if len(records) != 1440:
        raise ValueError(f"Invalid record count: {len(records)}")

    start = datetime.fromisoformat(archive_date)
    start = start.replace(tzinfo=timezone.utc)

    for i, record in enumerate(records):
        expected = start + timedelta(minutes=i)

        if record["open_at"] != expected:
            raise ValueError(
                f"Row {i + 1}: expected {expected}, "
                f"received {record['open_at']}"
            )


def process_archive(path, archive_date):
    records = []

    for i, row in enumerate(read_archive(path), start=1):
        try:
            record = parse_row(row)
            validate_record(record)
            records.append(record)
        except (ValueError, InvalidOperation, OverflowError) as error:
            raise ValueError(f"{path.name}, row {i}: {error}") from error

    try:
        validate_sequence(records, archive_date)
    except ValueError as error:
        raise ValueError(f"{path.name}: {error}") from error

    return records


def write_csv_files(archives, records):
    with (DATA_DIR / "data_archive.csv").open("w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)
        writer.writerow(["source_url", "coverage", "sha256", "byte_count"])
        writer.writerows(archives)

    with (DATA_DIR / "market_record.csv").open("w", newline="", encoding="utf-8") as file:
        fields = [
            "source_url", "open_at", "open_price", "close_price",
            "high_price", "low_price", "base_volume", "trade_count"
        ]

        writer = csv.DictWriter(file, fieldnames=fields)
        writer.writeheader()
        writer.writerows(records)


def process_archive(path, archive_date):
    records = []

    for i, row in enumerate(read_archive(path), start=1):
        try:
            record = parse_row(row)
            validate_record(record)
            records.append(record)
        except (ValueError, InvalidOperation, OverflowError) as error:
            raise ValueError(f"{path.name}, row {i}: {error}") from error

    try:
        validate_sequence(records, archive_date)
    except ValueError as error:
        raise ValueError(f"{path.name}: {error}") from error

    return records


if __name__ == "__main__":
    day = datetime(2024, 7, 1).date()
    end = datetime(2024, 9, 30).date()

    archives = []
    records = []

    while day <= end:
        path = DATA_DIR / f"BTCUSDT-1m-{day}.zip"
        daily_records = process_archive(path, str(day))

        source_url = BASE_URL + path.name
        sha256 = hashlib.sha256(path.read_bytes()).hexdigest()
        coverage = f"[{day},{day + timedelta(days=1)})"

        archives.append([
            source_url, coverage, sha256, path.stat().st_size
        ])

        #ссцвязь каждой записи с исходным архивом
        for record in daily_records:
            record["source_url"] = source_url
            records.append(record)

        print(day, len(daily_records), "OK")

        day += timedelta(days=1)

    # сохраняю только после проверки всех архивов
    write_csv_files(archives, records)

    print("Archives:", len(archives))
    print("Rows:", len(records))
    print("CSV files created")