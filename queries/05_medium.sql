-- объём торгов и число сделок за каждый день июля 2024 года
select lower(a.coverage)  as trading_date,
       sum(m.base_volume) as total_volume,
       sum(m.trade_count) as total_trades
from data_archive as a, market_record as m
where a.data_archive_id = m.data_archive_id
  and lower(a.coverage) between '2024-07-01' and '2024-07-31'
  and m.open_at >= '2024-07-01 00:00:00+00'
  and m.open_at <  '2024-08-01 00:00:00+00'
group by a.coverage
order by trading_date;
