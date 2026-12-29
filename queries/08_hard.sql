-- все дни проверки с наибольшим числом минут, в которые волатильность превысила порог
with daily_spikes as (
    select (f.open_at at time zone 'UTC')::date as trading_date,
           count(*) filter (where f.future_volatility > e.spike_threshold) as spike_count
    from feature_rows as f, evaluation_period as e
    where e.test_period @> f.open_at
    group by trading_date
), ranked as (
    select trading_date, spike_count,
           rank() over (order by spike_count desc) as place
    from daily_spikes
)
select trading_date, spike_count
from ranked
where place = 1
order by trading_date;
