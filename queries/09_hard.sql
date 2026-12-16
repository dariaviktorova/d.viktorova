-- Средний объём торгов и среднее число сделок за 15 минут
-- перед всплеском и в остальных случаях на неделях проверки
select f.future_volatility > e.spike_threshold as spike,
       count(*)         as record_count,
       avg(f.volume_15) as avg_volume,
       avg(f.trades_15) as avg_trades
from feature_rows as f
join evaluation_period as e on f.open_at <@ e.test_period
group by spike
order by spike;
