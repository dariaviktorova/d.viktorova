import csv
import hashlib
import io
import zipfile
from datetime import date, datetime, timedelta, timezone
from pathlib import Path


DATA_DIR = Path(__file__).resolve().parent / "data"
BASE_URL = "https://data.binance.vision/data/spot/daily/klines/BTCUSDT/1m/"


def read_archive(path):
    #сверяю архив с контрольной суммой Binance
    checksum = Path(str(path) + ".CHECKSUM")
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if checksum.read_text().split()[:1] != [digest]:
        raise ValueError(f"Checksum mismatch: {path.name}")

    with zipfile.ZipFile(path) as archive:
        text = archive.read(path.stem + ".csv").decode("utf-8")

    return digest, list(csv.reader(io.StringIO(text)))


def write_minutes(writer, rows, day, url):
    #в сутках 1440 минут, пропусков быть не должно
    if len(rows) != 1440:
        raise ValueError(f"Incomplete day: {day}")

    start = datetime(day.year, day.month, day.day, tzinfo=timezone.utc)
    for i, row in enumerate(rows):
        time = start + timedelta(minutes=i)
        if len(row) != 12 or int(row[0]) != int(time.timestamp()) * 1000:
            raise ValueError(f"Invalid record: {day}, row {i + 1}")

        #цена в конце минуты записана в пятом столбце
        writer.writerow([url, time, row[1], row[4], row[2], row[3], row[5], row[8]])


if __name__ == "__main__":
    with (
        (DATA_DIR / "data_archive.csv").open("w", newline="", encoding="utf-8") as files,
        (DATA_DIR / "market_record.csv").open("w", newline="", encoding="utf-8") as minutes
    ):
        archives = csv.writer(files)
        records = csv.writer(minutes)
        archives.writerow(["source_url", "coverage", "sha256", "byte_count"])
        records.writerow([
            "source_url", "open_at", "open_price", "close_price",
            "high_price", "low_price", "base_volume", "trade_count"
        ])

        day = date(2024, 7, 1)
        while day <= date(2024, 9, 30):
            path = DATA_DIR / f"BTCUSDT-1m-{day}.zip"
            url = BASE_URL + path.name
            digest, rows = read_archive(path)
            write_minutes(records, rows, day, url)

            tomorrow = day + timedelta(days=1)
            archives.writerow([url, f"[{day},{tomorrow})", digest, path.stat().st_size])
            day = tomorrow
