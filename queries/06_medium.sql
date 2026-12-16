-- Как менялся вес недавних колебаний цены в прогнозе A от недели к неделе?

select lower(e.test_period) at time zone 'UTC' as test_start,
    p.coefficient
from evaluation_period e
join model_run r
    on e.evaluation_period_id = r.evaluation_period_id
join model_parameter p
    on r.model_run_id = p.model_run_id
where r.variant = 'A'
    and p.parameter_name = 'past_volatility'
order by lower(e.test_period), r.model_run_id;
