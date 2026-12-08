-- какой порог всплеска использовался в каждом эксперименте?

select lower(test_period) at time zone 'UTC' as test_start,
    upper(test_period) at time zone 'UTC' as test_end,
    spike_threshold
from evaluation_period
order by lower(test_period), evaluation_period_id;