import hashlib
from datetime import date, timedelta
from http.client import HTTPException
from urllib.request import urlopen

from prepare_data import BASE_URL, DATA_DIR


def download(filename):
    #если связь прервалась, пробую ещё раз, всего до трёх попыток
    for attempt in range(3):
        try:
            with urlopen(BASE_URL + filename, timeout=30) as response:
                (DATA_DIR / filename).write_bytes(response.read())
            return
        except (OSError, HTTPException):
            if attempt == 2:
                raise


DATA_DIR.mkdir(exist_ok=True)
day = date(2024, 7, 1)

while day <= date(2024, 9, 30):
    name = f"BTCUSDT-1m-{day}.zip"

    #проверяю, можно ли взять уже скачанный архив
    path = DATA_DIR / name
    checksum = DATA_DIR / (name + ".CHECKSUM")
    if path.exists() and checksum.exists():
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        if checksum.read_text().split()[:1] == [digest]:
            day += timedelta(days=1)
            continue

    #скачиваю архив за день и файл с контрольной суммой
    download(name)
    download(name + ".CHECKSUM")
    day += timedelta(days=1)
