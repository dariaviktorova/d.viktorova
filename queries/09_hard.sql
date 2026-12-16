-- Как различались средний объём и число сделок за последние 15 минут
-- перед всплеском и в остальных случаях на неделях проверки?

select
    f.future_volatility > e.spike_threshold as spike,
    count(*) as record_count,
    avg(f.volume_15) as avg_volume,
    avg(f.trades_15) as avg_trades
from feature_rows f
join evaluation_period e
    on f.open_at <@ e.test_period
-- отдельно считаю средние для минут со всплеском и без него
group by spike
order by spike;
