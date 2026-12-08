-- для каких 10 минут модель B предсказала наибольшую вероятность всплеска с 5 по 11 августа?

select m.open_at at time zone 'UTC' as open_at_utc,
    m.close_price,
    m.base_volume,
    m.trade_count,
    p.probability
from prediction p
join market_record m
    on p.market_record_id = m.market_record_id
join model_run r
    on p.model_run_id = r.model_run_id
join evaluation_period e
    on r.evaluation_period_id = e.evaluation_period_id
where r.variant = 'B'
    and lower(e.test_period) = '2024-08-05 00:00:00+00'
order by p.probability desc, m.open_at
limit 10;
