-- В какие дни проверки было больше всего минут с последующим всплеском?

with daily_spikes as (
    select (f.open_at at time zone 'UTC')::date as trading_date,
        count(*) filter (
            where f.future_volatility > e.spike_threshold
        ) as spike_count
    from feature_rows f
    join evaluation_period e on f.open_at <@ e.test_period
    group by trading_date
),
-- если максимум одинаковый, оставляю все такие дни
ranking as (
    select trading_date, spike_count,
        rank() over (order by spike_count desc) as place
    from daily_spikes
)
select trading_date, spike_count
from ranking
where place = 1
order by trading_date;
