-- Коэффициент при волатильности за последние 15 минут в модели A по неделям
select lower(e.test_period) at time zone 'UTC' as test_start,
       p.coefficient
from evaluation_period as e
join model_run as r using (evaluation_period_id)
join model_parameter as p using (model_run_id)
where r.variant = 'A'
  and p.parameter_name = 'past_volatility'
order by lower(e.test_period), r.model_run_id;
