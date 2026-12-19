-- число архивов за август 2024 года и их общий размер в байтах
select count(*)        as archive_count,
       sum(byte_count) as total_bytes
from data_archive
where lower(coverage) between '2024-08-01' and '2024-08-31';
