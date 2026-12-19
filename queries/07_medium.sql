-- за какие десять минут с 5 по 11 августа 2024 года модель B
-- дала самые высокие вероятности всплеска? при равенстве берём более ранние минуты.
select m.open_at at time zone 'UTC' as open_at_utc,
       m.close_price, m.base_volume, m.trade_count,
       p.probability
from evaluation_period as e, model_run as r,
     prediction as p, market_record as m
where e.evaluation_period_id = r.evaluation_period_id
  and r.model_run_id = p.model_run_id
  and p.market_record_id = m.market_record_id
  and r.variant = 'B'
  and lower(e.test_period) = '2024-08-05 00:00:00+00'
order by p.probability desc, m.open_at
limit 10;
