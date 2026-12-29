begin isolation level repeatable read read only;
set local time zone 'UTC';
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
commit;
