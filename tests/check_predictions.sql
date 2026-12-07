set timezone = 'UTC';

-- количество записей во всех таблицах
select 'data_archive' as table_name, count(*) from data_archive
union all
select 'market_record', count(*) from market_record
union all
select 'evaluation_period', count(*) from evaluation_period
union all
select 'model_run', count(*) from model_run
union all
select 'model_parameter', count(*) from model_parameter
union all
select 'prediction', count(*) from prediction;

--на каждый период должно быть по 2 модели
select e.evaluation_period_id, count(r.model_run_id)
from evaluation_period e
left join model_run r
    on e.evaluation_period_id = r.evaluation_period_id
group by e.evaluation_period_id
having count(r.model_run_id) <> 2;

-- по 10080 прогнозов у каждой модели
select r.model_run_id, count(p.prediction_id)
from model_run r
left join prediction p on r.model_run_id = p.model_run_id
group by r.model_run_id
having count(p.prediction_id) <> 10080;

--проверка кол-ва коэфициентов
select r.model_run_id, r.variant, count(p.model_parameter_id)
from model_run r
left join model_parameter p on r.model_run_id = p.model_run_id
group by r.model_run_id, r.variant
having count(p.model_parameter_id) <>
    case when r.variant = 'A' then 3 else 5 end;

-- прогнозы вне тестового периода
select count(*)
from prediction p
join market_record m on p.market_record_id = m.market_record_id
join model_run r on p.model_run_id = r.model_run_id
join evaluation_period e
    on r.evaluation_period_id = e.evaluation_period_id
where not (m.open_at <@ e.test_period);