import unittest
from datetime import timedelta
from decimal import Decimal, InvalidOperation
from pathlib import Path
from tempfile import TemporaryDirectory

from prepare_data import (
    parse_row,
    validate_record,
    validate_sequence,
    read_archive
)


class TestData(unittest.TestCase):

    #мсходная строка для тестов
    def setUp(self):
        self.row = [
            "1719792000000",
            "60000", "60200", "59900", "60100",
            "2.5", "1719792059999", "150000",
            "120", "1.5", "90000", "0"
        ]

    def test_valid_record(self):
        validate_record(parse_row(self.row))

    def test_invalid_field_count(self):
        # убираю последнее поле, должна быть ошибка
        with self.assertRaises(ValueError):
            parse_row(self.row[:-1])

    def test_invalid_number(self):
        self.row[1] = "abc"

        with self.assertRaises(InvalidOperation):
            parse_row(self.row)

    # проверка на подстановку недопустимых значений
    def test_invalid_values(self):
        values = [
            ("low_price", Decimal("0")),
            ("high_price", Decimal("59800")),
            ("close_price", Decimal("60300")),
            ("open_price", Decimal("NaN")),
            ("close_price", Decimal("Infinity")),
            ("base_volume", Decimal("-1")),
            ("trade_count", -1),
            ("trade_count", 2147483648)
        ]

        for field, value in values:
            record = parse_row(self.row)
            record[field] = value

            with self.assertRaises(ValueError, msg=field):
                validate_record(record)

    def test_boundary_values(self):
        record = parse_row(self.row)

        # нолики могут быть
        record["base_volume"] = Decimal("0")
        record["trade_count"] = 0
        validate_record(record)

        # максимальное значение integer
        record["trade_count"] = 2147483647
        validate_record(record)

    def test_time_sequence(self):
        records = []

        for i in range(1440):
            record = parse_row(self.row)
            record["open_at"] += timedelta(minutes=i)
            records.append(record)

        validate_sequence(records, "2024-07-01")

        #аустой список и неполные сутки, будет ошибка
        with self.assertRaises(ValueError):
            validate_sequence([], "2024-07-01")

        with self.assertRaises(ValueError):
            validate_sequence(records[:-1], "2024-07-01")

        # меняю порядок первых двух записей
        records[0], records[1] = records[1], records[0]

        with self.assertRaises(ValueError):
            validate_sequence(records, "2024-07-01")

        # две одинаковые минуты, должна быть ошибка
        records[1] = records[0]

        with self.assertRaises(ValueError):
            validate_sequence(records, "2024-07-01")

    def test_invalid_checksum(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "test.zip"
            checksum = Path(str(path) + ".CHECKSUM")

            path.write_bytes(b"test data")
            checksum.write_text("0" * 64)

            # хеи не совпадают, должна быть ошибка
            with self.assertRaisesRegex(ValueError, "Checksum mismatch"):
                read_archive(path)

    def test_missing_file(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "missing.zip"

            with self.assertRaises(FileNotFoundError):
                read_archive(path)


if __name__ == "__main__":
    unittest.main()

    #e,tqnt vtyz gj;frkqcnf