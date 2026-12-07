\set ON_ERROR_STOP on

begin;

set local timezone = 'UTC';

create temp table stage_period (
    period integer primary key,
    train_period tstzrange not null,
    test_period tstzrange not null,
    spike_threshold double precision not null
);

create temp table stage_run (
    period integer references stage_period (period),
    variant text,
    primary key (period, variant)
);

create temp table stage_parameter (
    period integer,
    variant text,
    parameter_name text,
    coefficient double precision not null,
    primary key (period, variant, parameter_name),
    foreign key (period, variant)
        references stage_run (period, variant)
);

create temp table stage_prediction (
    period integer,
    variant text,
    open_at timestamptz,
    probability double precision not null,
    primary key (period, variant, open_at),
    foreign key (period, variant)
        references stage_run (period, variant)
);

\copy stage_period (period, train_period, test_period, spike_threshold) from 'data/evaluation_period.csv' with (format csv, header true)
\copy stage_run (period, variant) from 'data/model_run.csv' with (format csv, header true)
\copy stage_parameter (period, variant, parameter_name, coefficient) from 'data/model_parameter.csv' with (format csv, header true)
\copy stage_prediction (period, variant, open_at, probability) from 'data/prediction.csv' with (format csv, header true)

-- проверрка минут и границ тестового периода
do $$
begin
    if exists (
        select 1
        from stage_prediction p
        join stage_period e on p.period = e.period
        left join market_record m on p.open_at = m.open_at
        where m.market_record_id is null
            or not (p.open_at <@ e.test_period)
    ) then
        raise exception 'Invalid prediction time';
    end if;
end;
$$;

--сначала периоды
insert into evaluation_period (
    train_period, test_period, spike_threshold
)
select train_period, test_period, spike_threshold
from stage_period
on conflict (train_period, test_period) do nothing;

-- проверка порога при повторной загрузке
do $$
begin
    if exists (
        select train_period, test_period, spike_threshold
        from stage_period
        except
        select train_period, test_period, spike_threshold
        from evaluation_period
    ) then
        raise exception 'Period data mismatch';
    end if;
end;
$$;

-- теперь запуски моделей
insert into model_run (evaluation_period_id, variant)
select e.evaluation_period_id, r.variant
from stage_run r
join stage_period s on r.period = s.period
join evaluation_period e
    on s.train_period = e.train_period
    and s.test_period = e.test_period
on conflict (evaluation_period_id, variant) do nothing;

-- соответствие временных номеров и настоящих id
create temp table run_map as
select s.period, r.variant, r.model_run_id
from stage_period s
join evaluation_period e
    on s.train_period = e.train_period
    and s.test_period = e.test_period
join model_run r
    on e.evaluation_period_id = r.evaluation_period_id;

--коэфициенты моделей
insert into model_parameter (
    model_run_id, parameter_name, coefficient
)
select r.model_run_id, p.parameter_name, p.coefficient
from stage_parameter p
join run_map r
    on p.period = r.period
    and p.variant = r.variant
on conflict (model_run_id, parameter_name) do nothing;

-- прогнозы
insert into prediction (
    model_run_id, market_record_id, probability
)
select r.model_run_id, m.market_record_id, p.probability
from stage_prediction p
join run_map r
    on p.period = r.period
    and p.variant = r.variant
join market_record m on p.open_at = m.open_at
on conflict (model_run_id, market_record_id) do nothing;

-- при повторном импорте значения должны совпадать
do $$
begin
    if exists (
        select period, variant, parameter_name, coefficient
        from stage_parameter
        except
        select r.period, r.variant, p.parameter_name, p.coefficient
        from model_parameter p
        join run_map r on p.model_run_id = r.model_run_id
    ) then
        raise exception 'Parameter data mismatch';
    end if;

    if exists (
        select period, variant, open_at, probability
        from stage_prediction
        except
        select r.period, r.variant, m.open_at, p.probability
        from prediction p
        join run_map r on p.model_run_id = r.model_run_id
        join market_record m
            on p.market_record_id = m.market_record_id
    ) then
        raise exception 'Prediction data mismatch';
    end if;
end;
$$;

select count(*) from evaluation_period;
select count(*) from model_run;
select count(*) from model_parameter;
select count(*) from prediction;

commit;