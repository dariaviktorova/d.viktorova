-- Как менялась цена с 12:00 до 12:10 1 июля 2024 года (UTC)?

select open_at at time zone 'UTC' as open_at_utc,
    open_price, close_price, high_price, low_price
from market_record
where open_at >= '2024-07-01 12:00:00+00'
    and open_at < '2024-07-01 12:10:00+00'
order by open_at;
