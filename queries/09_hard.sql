-- отличаются ли средний объем торгов и количество сделок
-- за 15 минут перед всплеском и в остальное время?

with returns as (
    select open_at, base_volume, trade_count,
        case
            when open_at - lag(open_at) over (order by open_at) = interval '1 minute'
            then ln(close_price / lag(close_price) over (order by open_at))
        end as log_return
    from market_record
),
features as (
    select open_at,
        sum(base_volume) over past_window as volume_15,
        sum(trade_count) over past_window as trades_15,
        sqrt(sum(log_return * log_return) over future_window) as future_volatility,
        count(log_return) over past_window as past_count,
        count(log_return) over future_window as future_count
    from returns
    window
        past_window as (
            order by open_at
            rows between 14 preceding and current row
        ),
        future_window as (
            order by open_at
            rows between 1 following and 15 following
        )
)
select
    f.future_volatility > e.spike_threshold as spike,
    count(*) as record_count,
    avg(f.volume_15) as avg_volume,
    avg(f.trades_15) as avg_trades
from features f
join evaluation_period e
    on f.open_at <@ e.test_period
where f.past_count = 15
    and f.future_count = 15
group by spike
order by spike;