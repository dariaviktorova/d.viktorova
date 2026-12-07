import hashlib
from datetime import date, timedelta
from urllib.request import urlopen
from http.client import HTTPException

from prepare_data import DATA_DIR, BASE_URL


def download(path):
    with urlopen(BASE_URL + path.name, timeout=30) as response:
        path.write_bytes(response.read())


def check_hash(path, checksum):
    if not path.exists() or not checksum.exists():
        return False

    parts = checksum.read_text(encoding="utf-8").split()
    actual = hashlib.sha256(path.read_bytes()).hexdigest()

    return bool(parts) and parts[0].lower() == actual


day = date(2024, 7, 1)
end = date(2024, 9, 30)
failed = []
count = 0

DATA_DIR.mkdir(exist_ok=True)

while day <= end:
    path = DATA_DIR / f"BTCUSDT-1m-{day}.zip"
    checksum = DATA_DIR / (path.name + ".CHECKSUM")

    try:
        # если архив ужее есть и хеши совпадают, повторно не скачиваю
        if not check_hash(path, checksum):
            download(path)
            download(checksum)

        if not check_hash(path, checksum):
            raise ValueError("Checksum mismatch")

        print(day, "OK")
        count += 1

    except (OSError, ValueError, HTTPException) as error:
        print(day, error)
        failed.append(f"{day}: {error}")

    day += timedelta(days=1)


#Джаты, за которые не удалось скачать данные
(DATA_DIR / "failed_downloads.txt").write_text(
    "\n".join(failed), encoding="utf-8"
)

print("Valid archives:", count)
print("Failed:", len(failed))