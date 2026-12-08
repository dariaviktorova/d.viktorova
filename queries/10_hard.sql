-- какая модель точнее предсказывает всплески в каждом эксперименте?

with returns as (
    select market_record_id, open_at,
        case
            when open_at - lag(open_at) over (order by open_at) = interval '1 minute'
            then ln(close_price / lag(close_price) over (order by open_at))
        end as log_return
    from market_record
),
volatility as (
    select market_record_id, open_at,
        sqrt(sum(log_return * log_return) over future_window) as future_volatility,
        count(log_return) over future_window as future_count
    from returns
    window future_window as (
        order by open_at
        rows between 1 following and 15 following
    )
),
comparison as (
    select e.evaluation_period_id,
        lower(e.test_period) as test_start,
        (v.future_volatility > e.spike_threshold)::integer as actual,
        pa.probability as probability_a,
        pb.probability as probability_b
    from volatility v
    join evaluation_period e
        on v.open_at <@ e.test_period
    join model_run a
        on a.evaluation_period_id = e.evaluation_period_id
        and a.variant = 'A'
    join model_run b
        on b.evaluation_period_id = e.evaluation_period_id
        and b.variant = 'B'
    join prediction pa
        on pa.model_run_id = a.model_run_id
        and pa.market_record_id = v.market_record_id
    join prediction pb
        on pb.model_run_id = b.model_run_id
        and pb.market_record_id = v.market_record_id
    where v.future_count = 15
)
select test_start at time zone 'UTC' as test_start_utc,
    count(*) as record_count,
    avg(power(probability_a - actual, 2)) as brier_a,
    avg(power(probability_b - actual, 2)) as brier_b
from comparison
group by evaluation_period_id, test_start
order by test_start;