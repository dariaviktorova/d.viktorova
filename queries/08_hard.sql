-- в какие дни наблюдалось наибольшее количество всплесков?

with returns as (
    select open_at,
        case
            when open_at - lag(open_at) over (order by open_at) = interval '1 minute'
            then ln(close_price / lag(close_price) over (order by open_at))
        end as log_return
    from market_record
),
volatility as (
    select open_at,
        sqrt(sum(log_return * log_return) over future_window) as future_volatility,
        count(log_return) over future_window as future_count
    from returns
    window future_window as (
        order by open_at
        rows between 1 following and 15 following
    )
),
daily_spikes as (
    select (v.open_at at time zone 'UTC')::date as trading_date,
        count(*) filter (
            where v.future_volatility > e.spike_threshold
        ) as spike_count
    from volatility v
    join evaluation_period e
        on v.open_at <@ e.test_period
    where v.future_count = 15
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