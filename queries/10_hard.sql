-- Средняя квадратичная ошибка прогнозов A и B по неделям.
-- Для сравнения берём прогнозы на одну и ту же минуту.
with comparison as (
    select e.evaluation_period_id,
           lower(e.test_period) as test_start,
           (f.future_volatility > e.spike_threshold)::integer as actual,
           pa.probability as probability_a,
           pb.probability as probability_b
    from feature_rows as f
    join evaluation_period as e on f.open_at <@ e.test_period
    join model_run as a
      on a.evaluation_period_id = e.evaluation_period_id
     and a.variant = 'A'
    join model_run as b
      on b.evaluation_period_id = e.evaluation_period_id
     and b.variant = 'B'
    join prediction as pa
      on pa.model_run_id = a.model_run_id
     and pa.market_record_id = f.market_record_id
    join prediction as pb
      on pb.model_run_id = b.model_run_id
     and pb.market_record_id = f.market_record_id
)
select test_start at time zone 'UTC' as test_start_utc,
       count(*) as record_count,
       avg(power(probability_a - actual, 2)) as brier_a,
       avg(power(probability_b - actual, 2)) as brier_b
from comparison
group by evaluation_period_id, test_start
order by test_start;
