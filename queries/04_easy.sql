-- Число архивов за август 2024 года и их общий размер в байтах
select count(*)        as archive_count,
       sum(byte_count) as total_bytes
from data_archive
where coverage <@ daterange('2024-08-01', '2024-09-01', '[)');
