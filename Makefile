SHELL := /bin/bash
.PHONY: db check dump

run = docker compose exec -T -w / db
psql = $(run) psql -X -q -U postgres -v ON_ERROR_STOP=1

db:
	@docker compose up -d --wait
	@$(psql) -d postgres < d.viktorova.sql > /dev/null

check:
	@for file in queries/*.sql; do \
		echo "$$file"; \
		$(psql) -d d.viktorova < "$$file" || exit 1; \
		(echo 'EXPLAIN (ANALYZE, BUFFERS)'; cat "$$file") | $(psql) -d d.viktorova || exit 1; \
	done

#сначала таблицы, затем данные, ограничения, индексы и представление
dump:
	@echo 'drop database if exists "d.viktorova";' > d.viktorova.sql.tmp
	@echo "create database \"d.viktorova\" template template0 encoding 'UTF8' locale 'C';" >> d.viktorova.sql.tmp
	@printf '%s\n' '\connect "d.viktorova"' >> d.viktorova.sql.tmp
	@sed '/^alter table/,$$d' db/schema.sql >> d.viktorova.sql.tmp
	@set -o pipefail; $(run) pg_dump -U postgres --data-only -d d.viktorova | \
		sed -n '/^COPY /,/^\\\.$$/p; /^SELECT pg_catalog.setval/p' >> d.viktorova.sql.tmp
	@sed -n '/^alter table/,$$p' db/schema.sql >> d.viktorova.sql.tmp
	@mv d.viktorova.sql.tmp d.viktorova.sql
