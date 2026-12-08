-- в какие 10 минут объем торгов был наибольшим?

select open_at at time zone 'UTC' as open_at_utc,
    base_volume, trade_count
from market_record
order by base_volume desc, open_at
limit 10;
