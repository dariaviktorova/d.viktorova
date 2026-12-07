\set ON_ERROR_STOP on

begin;

set local timezone = 'UTC';

create temp table stage_archive (
    source_url text primary key,
    coverage daterange not null,
    sha256 text not null,
    byte_count bigint not null
);

create temp table stage_record (
    source_url text not null,
    open_at timestamptz primary key,
    open_price numeric not null,
    close_price numeric not null,
    high_price numeric not null,
    low_price numeric not null,
    base_volume numeric not null,
    trade_count integer not null
);

\copy stage_archive (source_url, coverage, sha256, byte_count) from 'data/data_archive.csv' with (format csv, header true)

\copy stage_record (source_url, open_at, open_price, close_price, high_price, low_price, base_volume, trade_count) from 'data/market_record.csv' with (format csv, header true)

select count(*) from stage_archive;
select count(*) from stage_record;

insert into data_archive (
    source_url, coverage, sha256, byte_count
)
select source_url, coverage, sha256, byte_count
from stage_archive
on conflict (source_url) do nothing;


insert into market_record (
    data_archive_id, open_at, open_price, close_price,
    high_price, low_price, base_volume, trade_count
)
select
    a.data_archive_id,
    r.open_at,
    r.open_price,
    r.close_price,
    r.high_price,
    r.low_price,
    r.base_volume,
    r.trade_count
from stage_record r
join data_archive a on r.source_url = a.source_url
on conflict (open_at) do nothing;


-- проверка на несовпадение данных при повторном импорте
do $$
begin
    if exists (
        select source_url, coverage, sha256, byte_count
        from stage_archive
        except
        select source_url, coverage, sha256, byte_count
        from data_archive
    ) then
        raise exception 'Archive data mismatch';
    end if;

    if exists (
        select source_url, open_at, open_price, close_price,
               high_price, low_price, base_volume, trade_count
        from stage_record
        except
        select a.source_url, r.open_at, r.open_price, r.close_price,
               r.high_price, r.low_price, r.base_volume, r.trade_count
        from market_record r
        join data_archive a on r.data_archive_id = a.data_archive_id
        where r.open_at::date <@ a.coverage
    ) then
        raise exception 'Market data mismatch';
    end if;
end;
$$;


select count(*) from data_archive;
select count(*) from market_record;

commit;