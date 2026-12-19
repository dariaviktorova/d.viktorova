-- объём торгов и число сделок за каждый день июля 2024 года
select lower(a.coverage)  as trading_date,
       sum(m.base_volume) as total_volume,
       sum(m.trade_count) as total_trades
from data_archive as a, market_record as m
where a.data_archive_id = m.data_archive_id
  and a.coverage <@ daterange('2024-07-01', '2024-08-01', '[)')
  and m.open_at >= '2024-07-01 00:00:00+00'
  and m.open_at <  '2024-08-01 00:00:00+00'
group by a.coverage
order by trading_date;
