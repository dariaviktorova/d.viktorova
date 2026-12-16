\set ON_ERROR_STOP on

begin;

set local timezone = 'UTC';

create temp table stage_period (
    period          integer primary key,
    train_period    tstzrange not null,
    test_period     tstzrange not null,
    spike_threshold double precision not null
);

create temp table stage_run (
    period  integer references stage_period (period),
    variant text,
    primary key (period, variant)
);

create temp table stage_parameter (
    period         integer,
    variant        text,
    parameter_name text,
    coefficient    double precision not null,
    primary key (period, variant, parameter_name),
    foreign key (period, variant)
        references stage_run (period, variant)
);

create temp table stage_prediction (
    period      integer,
    variant     text,
    open_at     timestamptz,
    probability double precision not null,
    primary key (period, variant, open_at),
    foreign key (period, variant)
        references stage_run (period, variant)
);

\copy stage_period from 'data/evaluation_period.csv' csv header
\copy stage_run from 'data/model_run.csv' csv header
\copy stage_parameter from 'data/model_parameter.csv' csv header
\copy stage_prediction from 'data/prediction.csv' csv header

-- Для каждого прогноза нужна запись за минуту из недели проверки.
do $$
begin
    if exists (
        select 1
        from stage_prediction as p
        join stage_period as e using (period)
        left join market_record as m using (open_at)
        where m.market_record_id is null
           or not (p.open_at <@ e.test_period)
    ) then
        raise exception 'Invalid prediction time';
    end if;
end;
$$;

insert into evaluation_period (
    train_period, test_period, spike_threshold
)
select train_period, test_period, spike_threshold
from stage_period
order by period;

insert into model_run (evaluation_period_id, variant)
select e.evaluation_period_id, r.variant
from stage_run as r
join stage_period as s using (period)
join evaluation_period as e using (train_period, test_period)
order by s.period, r.variant;

-- Номера запусков по неделе и варианту модели
create temp table run_map as
select s.period, r.variant, r.model_run_id
from stage_period as s
join evaluation_period as e using (train_period, test_period)
join model_run as r using (evaluation_period_id);

insert into model_parameter (
    model_run_id, parameter_name, coefficient
)
select r.model_run_id, p.parameter_name, p.coefficient
from stage_parameter as p
join run_map as r using (period, variant)
order by r.model_run_id, p.parameter_name;

insert into prediction (
    model_run_id, market_record_id, probability
)
select r.model_run_id, m.market_record_id, p.probability
from stage_prediction as p
join run_map as r using (period, variant)
join market_record as m using (open_at)
order by r.model_run_id, m.market_record_id;

commit;
