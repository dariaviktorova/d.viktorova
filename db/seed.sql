\set ON_ERROR_STOP on
begin;

-- пока у архивов нет номеров в базе, связываю записи по адресу файла
create temp table stage_archive (
    source_url text primary key,
    coverage daterange,
    sha256 text,
    byte_count bigint
);

create temp table stage_record (
    source_url text references stage_archive,
    open_at timestamptz primary key,
    open_price numeric,
    close_price numeric,
    high_price numeric,
    low_price numeric,
    base_volume numeric,
    trade_count integer
);

\copy stage_archive from 'data/data_archive.csv' csv header
\copy stage_record from 'data/market_record.csv' csv header

insert into data_archive (source_url, coverage, sha256, byte_count)
select source_url, coverage, sha256, byte_count
from stage_archive
order by coverage;

insert into market_record (
    data_archive_id, open_at, open_price, close_price,
    high_price, low_price, base_volume, trade_count
)
select a.data_archive_id, m.open_at, m.open_price, m.close_price,
       m.high_price, m.low_price, m.base_volume, m.trade_count
from stage_record m
join data_archive a on a.source_url = m.source_url
order by m.open_at;

commit;

-- сохраняю данные для обучения в порядке времени
\copy (select open_at, log_return, past_volatility, future_volatility, volume_15, trades_15 from feature_rows order by open_at) to 'data/features.csv' csv header
