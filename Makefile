.PHONY: db check dump

db:
	docker compose up -d --wait
	docker compose exec -T db psql -U postgres -v ON_ERROR_STOP=1 -d postgres < d.viktorova.sql

check:
	docker compose exec -T db psql -U postgres -d d.viktorova -v ON_ERROR_STOP=1 < tests/check_data.sql
	docker compose exec -T db psql -U postgres -d d.viktorova -v ON_ERROR_STOP=1 < tests/check_predictions.sql
	for file in queries/*.sql; do \
		echo "$$file"; \
		docker compose exec -T db psql -U postgres -d d.viktorova -v ON_ERROR_STOP=1 < "$$file" || exit 1; \
	done

dump:
	docker compose exec -T db pg_dump -U postgres --no-owner --no-privileges --clean --if-exists --create --encoding=UTF8 -d d.viktorova > d.viktorova.sql.tmp
	sed -i '/^SET \(statement_timeout\|lock_timeout\|idle_in_transaction_session_timeout\|transaction_timeout\|check_function_bodies\|xmloption\|client_min_messages\|row_security\|default_tablespace\|default_table_access_method\) = /d' d.viktorova.sql.tmp
	mv d.viktorova.sql.tmp d.viktorova.sql
	