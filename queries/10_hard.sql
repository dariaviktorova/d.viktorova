-- Какова средняя квадратичная ошибка прогнозов A и B по неделям?

with comparison as (
    select e.evaluation_period_id,
        lower(e.test_period) as test_start,
        (v.future_volatility > e.spike_threshold)::integer as actual,
        pa.probability as probability_a,
        pb.probability as probability_b
    from feature_rows v
    join evaluation_period e
        on v.open_at <@ e.test_period
    join model_run a
        on a.evaluation_period_id = e.evaluation_period_id
        and a.variant = 'A'
    join model_run b
        on b.evaluation_period_id = e.evaluation_period_id
        and b.variant = 'B'
    -- сравниваю оба прогноза для одной и той же минуты
    join prediction pa
        on pa.model_run_id = a.model_run_id
        and pa.market_record_id = v.market_record_id
    join prediction pb
        on pb.model_run_id = b.model_run_id
        and pb.market_record_id = v.market_record_id
)
select test_start at time zone 'UTC' as test_start_utc,
    count(*) as record_count,
    avg(power(probability_a - actual, 2)) as brier_a,
    avg(power(probability_b - actual, 2)) as brier_b
from comparison
group by evaluation_period_id, test_start
order by test_start;
