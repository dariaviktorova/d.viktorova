-- для каких 10 минут модель B предсказала наибольшую вероятность всплеска с 5 по 11 августа?
select m.open_at at time zone 'UTC' as open_at_utc,
    m.close_price,
    m.base_volume,
    m.trade_count,
    p.probability
from evaluation_period e
join model_run r
    on e.evaluation_period_id = r.evaluation_period_id
join lateral (
    select market_record_id, probability
    from prediction
    where model_run_id = r.model_run_id
    order by probability desc
    fetch first 10 rows with ties
) p on true
join market_record m
    on p.market_record_id = m.market_record_id
where r.variant = 'B'
    and lower(e.test_period) = '2024-08-05 00:00:00+00'
order by p.probability desc, m.open_at
limit 10;