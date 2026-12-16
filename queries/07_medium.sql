-- Десять минут с наибольшей вероятностью всплеска по модели B
-- за неделю с 5 по 11 августа 2024 года. При равенстве берём более ранние.
with best_predictions as (
    select p.market_record_id, p.probability
    from evaluation_period as e
    join model_run as r using (evaluation_period_id)
    join prediction as p using (model_run_id)
    where r.variant = 'B'
      and lower(e.test_period) = '2024-08-05 00:00:00+00'
    order by p.probability desc
    fetch first 10 rows with ties
)
select m.open_at at time zone 'UTC' as open_at_utc,
       m.close_price, m.base_volume, m.trade_count,
       p.probability
from best_predictions as p
join market_record as m using (market_record_id)
order by p.probability desc, m.open_at
limit 10;
