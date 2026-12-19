-- коэффициент при волатильности за последние 15 минут в модели A по неделям
select lower(e.test_period) at time zone 'UTC' as test_start,
       p.coefficient
from evaluation_period as e, model_run as r, model_parameter as p
where e.evaluation_period_id = r.evaluation_period_id
  and r.model_run_id = p.model_run_id
  and r.variant = 'A'
  and p.parameter_name = 'past_volatility'
order by lower(e.test_period), r.model_run_id;
