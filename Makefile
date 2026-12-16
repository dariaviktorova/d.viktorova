SHELL := /bin/bash
.PHONY: db check dump

psql = docker compose exec -T -w / -e PGOPTIONS=-cclient_min_messages=warning db psql -X -q -U postgres -v ON_ERROR_STOP=1

#восстановление базы из дампа
db:
	@mkdir -p data
	@docker compose --progress quiet up -d --wait
	@$(psql) -d postgres < d.viktorova.sql > /dev/null

#проверка запросов по порядку до первой ошибки
check:
	@for file in queries/*.sql; do \
		$(psql) -d d.viktorova < "$$file" || exit 1; \
	done

#порядок в дампе: таблицы, данные, ограничения и представление
dump:
	@echo 'drop database if exists "d.viktorova";' > d.viktorova.sql.tmp
	@echo "create database \"d.viktorova\" template template0 encoding 'UTF8' locale 'C';" >> d.viktorova.sql.tmp
	@printf '%s\n' '\connect "d.viktorova"' >> d.viktorova.sql.tmp
	@sed '/^alter table/,$$d' db/schema.sql >> d.viktorova.sql.tmp
	@set -o pipefail; docker compose exec -T db pg_dump -U postgres --data-only -d d.viktorova | \
		sed -n '/^COPY /,/^\\\.$$/p; /^SELECT pg_catalog.setval/p' >> d.viktorova.sql.tmp
	@sed -n '/^alter table/,$$p' db/schema.sql >> d.viktorova.sql.tmp
	@mv d.viktorova.sql.tmp d.viktorova.sql
