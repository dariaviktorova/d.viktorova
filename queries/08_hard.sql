-- Все дни проверки с наибольшим числом превышений порога
with daily_spikes as (
    select (f.open_at at time zone 'UTC')::date as trading_date,
           count(*) filter (where f.future_volatility > e.spike_threshold)
               as spike_count
    from feature_rows as f
    join evaluation_period as e on f.open_at <@ e.test_period
    group by trading_date
),
ranking as (
    select trading_date, spike_count,
           rank() over (order by spike_count desc) as place
    from daily_spikes
)
select trading_date, spike_count
from ranking
where place = 1
order by trading_date;
