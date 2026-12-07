set timezone = 'UTC';

create temp table feature_rows as
with returns as (
    select
        market_record_id,
        open_at,
        base_volume,
        trade_count,
        case
            when open_at - lag(open_at) over (order by open_at) = interval '1 minute'
            then ln(close_price / lag(close_price) over (order by open_at))
        end as log_return
    from market_record
),
features as (
    select
        market_record_id,
        open_at,
        log_return,
        sqrt(sum(log_return * log_return) over past_window) as past_volatility,
        sqrt(sum(log_return * log_return) over future_window) as future_volatility,
        sum(base_volume) over past_window as volume_15,
        sum(trade_count) over past_window as trades_15,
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

-- оставляю только полные окна
select
    market_record_id, open_at, log_return,
    past_volatility, future_volatility, volume_15, trades_15
from features
where past_count = 15 and future_count = 15;

select count(*), min(open_at), max(open_at)
from feature_rows;

\copy (select * from feature_rows order by open_at) to 'data/features.csv' with (format csv, header true)