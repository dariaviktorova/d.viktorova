-- Для каких 10 минут с 5 по 11 августа прогноз B дал самые высокие оценки
-- вероятности всплеска в следующие 15 минут?

with best_predictions as (
    select p.market_record_id, p.probability
    from evaluation_period e
    join model_run r on r.evaluation_period_id = e.evaluation_period_id
    join prediction p on p.model_run_id = r.model_run_id
    where r.variant = 'B'
        and lower(e.test_period) = '2024-08-05 00:00:00+00'
    order by p.probability desc
    -- при равенстве на десятом месте сначала беру все совпадения
    fetch first 10 rows with ties
)
select m.open_at at time zone 'UTC' as open_at_utc,
    m.close_price,
    m.base_volume,
    m.trade_count,
    p.probability
from best_predictions p
join market_record m on m.market_record_id = p.market_record_id
order by p.probability desc, m.open_at
limit 10;
