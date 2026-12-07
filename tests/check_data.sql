set timezone = 'UTC';

select count(*) from data_archive;

select count(*), min(open_at), max(open_at)
from market_record;

-- неполные сутки
select open_at::date, count(*)
from market_record
group by open_at::date
having count(*) <> 1440;

-- записи вне периода архива
select count(*)
from market_record r
join data_archive a on r.data_archive_id = a.data_archive_id
where not (r.open_at::date <@ a.coverage);
