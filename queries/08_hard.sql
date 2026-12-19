-- все дни проверки с наибольшим числом превышений порога
with daily_spikes as (
    select (f.open_at at time zone 'UTC')::date as trading_date,
           sum(case when f.future_volatility > e.spike_threshold
                    then 1 else 0 end) as spike_count
    from feature_rows as f, evaluation_period as e
    where e.test_period @> f.open_at
    group by trading_date
)
select trading_date, spike_count
from daily_spikes
where spike_count = (select max(spike_count) from daily_spikes)
order by trading_date;
