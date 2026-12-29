begin isolation level repeatable read read only;
set local time zone 'UTC';
select $ddl$drop database if exists "d.viktorova";
create database "d.viktorova" template template0 encoding 'UTF8' locale 'C';
\connect "d.viktorova"
create table data_archive (
    data_archive_id bigint generated always as identity,
    source_url      text not null,
    coverage        daterange not null,
    sha256          text not null,
    byte_count      bigint not null
);

create table market_record (
    market_record_id bigint generated always as identity,
    data_archive_id  bigint not null,
    open_at          timestamptz not null,
    open_price       numeric not null,
    close_price      numeric not null,
    high_price       numeric not null,
    low_price        numeric not null,
    base_volume      numeric not null,
    trade_count      integer not null
);

create table evaluation_period (
    evaluation_period_id bigint generated always as identity,
    train_period         tstzrange not null,
    test_period          tstzrange not null,
    spike_threshold      double precision not null
);

create table model_run (
    model_run_id         bigint generated always as identity,
    evaluation_period_id bigint not null,
    variant              text not null
);

create table prediction (
    prediction_id    bigint generated always as identity,
    model_run_id     bigint not null,
    market_record_id bigint not null,
    probability      double precision not null
);

create table model_parameter (
    model_parameter_id bigint generated always as identity,
    model_run_id       bigint not null,
    parameter_name     text not null,
    coefficient        double precision not null
);$ddl$;
select 'COPY public.data_archive (data_archive_id, source_url, coverage, sha256, byte_count) FROM stdin;';
copy (select data_archive_id, source_url, coverage, sha256, byte_count from public.data_archive order by data_archive_id) to stdout;
select '\.';
select 'COPY public.evaluation_period (evaluation_period_id, train_period, test_period, spike_threshold) FROM stdin;';
copy (select evaluation_period_id, train_period, test_period, spike_threshold from public.evaluation_period order by evaluation_period_id) to stdout;
select '\.';
select 'COPY public.market_record (market_record_id, data_archive_id, open_at, open_price, close_price, high_price, low_price, base_volume, trade_count) FROM stdin;';
copy (select market_record_id, data_archive_id, open_at, open_price, close_price, high_price, low_price, base_volume, trade_count from public.market_record order by market_record_id) to stdout;
select '\.';
select 'COPY public.model_run (model_run_id, evaluation_period_id, variant) FROM stdin;';
copy (select model_run_id, evaluation_period_id, variant from public.model_run order by model_run_id) to stdout;
select '\.';
select 'COPY public.model_parameter (model_parameter_id, model_run_id, parameter_name, coefficient) FROM stdin;';
copy (select model_parameter_id, model_run_id, parameter_name, coefficient from public.model_parameter order by model_parameter_id) to stdout;
select '\.';
select 'COPY public.prediction (prediction_id, model_run_id, market_record_id, probability) FROM stdin;';
copy (select prediction_id, model_run_id, market_record_id, probability from public.prediction order by prediction_id) to stdout;
select '\.';
select format('SELECT pg_catalog.setval(%L, %s, %L);', 'public.data_archive_data_archive_id_seq', last_value, is_called) from public.data_archive_data_archive_id_seq;
select format('SELECT pg_catalog.setval(%L, %s, %L);', 'public.evaluation_period_evaluation_period_id_seq', last_value, is_called) from public.evaluation_period_evaluation_period_id_seq;
select format('SELECT pg_catalog.setval(%L, %s, %L);', 'public.market_record_market_record_id_seq', last_value, is_called) from public.market_record_market_record_id_seq;
select format('SELECT pg_catalog.setval(%L, %s, %L);', 'public.model_parameter_model_parameter_id_seq', last_value, is_called) from public.model_parameter_model_parameter_id_seq;
select format('SELECT pg_catalog.setval(%L, %s, %L);', 'public.model_run_model_run_id_seq', last_value, is_called) from public.model_run_model_run_id_seq;
select format('SELECT pg_catalog.setval(%L, %s, %L);', 'public.prediction_prediction_id_seq', last_value, is_called) from public.prediction_prediction_id_seq;
select $ddl$alter table data_archive
    add constraint pk_data_archive
        primary key (data_archive_id),

    add constraint uq_data_archive_source_url
        unique (source_url),

    add constraint ck_data_archive_source_url
        check (source_url ~ '^https://[^[:space:]]+$'),

    add constraint ck_data_archive_sha256
        check (sha256 ~ '^[0-9a-f]{64}$'),

    add constraint ck_data_archive_byte_count
        check (byte_count > 0),

    add constraint ck_data_archive_coverage
        check (
            not isempty(coverage)
            and not lower_inf(coverage)
            and not upper_inf(coverage)
            and isfinite(lower(coverage))
            and isfinite(upper(coverage))
            and upper(coverage) - lower(coverage) = 1
        ),

    -- два файла не могут покрывать один и тот же день
    add constraint ex_data_archive_coverage
        exclude using gist (coverage with &&);

alter table market_record
    add constraint pk_market_record
        primary key (market_record_id),

    add constraint uq_market_record_open_at
        unique (open_at),

    add constraint ck_market_record_open_at
        check (
            isfinite(open_at)
            and open_at = date_trunc('minute', open_at, 'UTC')
        ),

    add constraint ck_market_record_prices
        check (
            low_price > 0
            and high_price < 'Infinity'::numeric
            and open_price between low_price and high_price
            and close_price between low_price and high_price
        ),

    add constraint ck_market_record_base_volume
        check (
            base_volume >= 0
            and base_volume < 'Infinity'::numeric
        ),

    add constraint ck_market_record_trade_count
        check (trade_count >= 0),

    add constraint fk_market_record_data_archive
        foreign key (data_archive_id)
        references data_archive (data_archive_id)
        on delete restrict
        on update restrict;

alter table evaluation_period
    add constraint pk_evaluation_period
        primary key (evaluation_period_id),

    add constraint ex_evaluation_period_test
        exclude using gist (test_period with &&),

    add constraint ck_evaluation_period_train
        check (
            not isempty(train_period)
            and not lower_inf(train_period)
            and not upper_inf(train_period)
            and isfinite(lower(train_period))
            and isfinite(upper(train_period))
            and lower_inc(train_period)
            and not upper_inc(train_period)
        ),

    add constraint ck_evaluation_period_test
        check (
            not isempty(test_period)
            and not lower_inf(test_period)
            and not upper_inf(test_period)
            and isfinite(lower(test_period))
            and isfinite(upper(test_period))
            and lower_inc(test_period)
            and not upper_inc(test_period)
        ),

    add constraint ck_evaluation_period_order
        check (upper(train_period) <= lower(test_period) - interval '15 minutes'),

    add constraint ck_evaluation_period_threshold
        check (
            spike_threshold >= 0
            and spike_threshold < 'Infinity'::double precision
        );

alter table model_run
    add constraint pk_model_run
        primary key (model_run_id),

    add constraint uq_model_run_period_variant
        unique (evaluation_period_id, variant),

    add constraint ck_model_run_variant
        check (variant in ('A', 'B')),

    add constraint fk_model_run_evaluation_period
        foreign key (evaluation_period_id)
        references evaluation_period (evaluation_period_id)
        on delete restrict
        on update restrict;

alter table prediction
    add constraint pk_prediction
        primary key (prediction_id),

    -- у одного запуска может быть только один прогноз на каждую минуту
    add constraint uq_prediction_run_record
        unique (model_run_id, market_record_id),

    add constraint ck_prediction_probability
        check (probability between 0 and 1),

    add constraint fk_prediction_model_run
        foreign key (model_run_id)
        references model_run (model_run_id)
        on delete restrict
        on update restrict,

    add constraint fk_prediction_market_record
        foreign key (market_record_id)
        references market_record (market_record_id)
        on delete restrict
        on update restrict;

alter table model_parameter
    add constraint pk_model_parameter
        primary key (model_parameter_id),

    add constraint uq_model_parameter_run_name
        unique (model_run_id, parameter_name),

    add constraint ck_model_parameter_name
        check (parameter_name ~ '^[a-z][a-z0-9_]*$'),

    add constraint ck_model_parameter_coefficient
        check (
            coefficient > '-Infinity'::double precision
            and coefficient < 'Infinity'::double precision
        ),

    add constraint fk_model_parameter_model_run
        foreign key (model_run_id)
        references model_run (model_run_id)
        on delete restrict
        on update restrict;

create index ix_market_record_data_archive_id
    on market_record (data_archive_id);

create index ix_prediction_market_record_id
    on prediction (market_record_id);

-- при равном объёме первой идёт более ранняя минута
create index ix_market_record_base_volume_open_at
    on market_record (base_volume desc, open_at);

-- одни и те же расчёты нужны для обучения и для запросов 8–10
create view feature_rows as
with prices as (
    select market_record_id, open_at, close_price, base_volume, trade_count,
           max(open_at) over previous_row as previous_time,
           max(close_price) over previous_row as previous_price
    from market_record
    -- в окно входит только одна строка перед текущей
    window previous_row as (
        order by open_at
        rows between 1 preceding and 1 preceding
    )
),
returns as (
    select market_record_id, open_at, base_volume, trade_count,
           case when open_at - previous_time = interval '1 minute'
                then ln(close_price / previous_price)
           end as log_return
    from prices
),
features as (
    select
        market_record_id,
        open_at,
        log_return,
        sqrt(sum(log_return * log_return) over past_window) as past_volatility,
        sqrt(sum(log_return * log_return) over future_window) as future_volatility,
        sum(base_volume) over past_window as volume_15,
        sum(trade_count) over past_window as trades_15,
        count(log_return) over past_window as past_count,
        count(log_return) over future_window as future_count
    from returns
    window
        -- текущая минута и 14 предыдущих
        past_window as (
            order by open_at
            rows between 14 preceding and current row
        ),
        -- следующие 15 минут
        future_window as (
            order by open_at
            rows between 1 following and 15 following
        )
)

-- для обоих интервалов нужны все 15 значений доходности.
select
    market_record_id, open_at, log_return,
    past_volatility, future_volatility, volume_15, trades_15
from features
where past_count = 15 and future_count = 15;$ddl$;
commit;
