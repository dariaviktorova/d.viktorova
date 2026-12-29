.PHONY: db

db:
	psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -f d.viktorova.sql
