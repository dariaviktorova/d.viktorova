-- Какой объём торгов и сколько сделок было за каждый день июля 2024 года?

select lower(a.coverage) as trading_date,
    sum(m.base_volume) as total_volume,
    sum(m.trade_count) as total_trades
from data_archive a
join market_record m
    on a.data_archive_id = m.data_archive_id
where a.coverage <@ daterange('2024-07-01', '2024-08-01', '[)')
    and m.open_at >= '2024-07-01 00:00:00+00'
    and m.open_at < '2024-08-01 00:00:00+00'
-- в каждом архиве данные за одни сутки
group by a.coverage
order by trading_date;
