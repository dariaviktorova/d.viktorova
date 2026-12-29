DB = d.viktorova
PSQL = psql -X -U postgres -v ON_ERROR_STOP=1

.PHONY: db check dump

db:
	$(PSQL) -d postgres -f $(DB).sql

check:
	$(PSQL) -P pager=off -d $(DB) $(addprefix -f ,$(sort $(wildcard queries/*.sql)))

dump:
	$(PSQL) -qAt -d $(DB) -f db/export.sql > $(DB).sql.tmp
	mv $(DB).sql.tmp $(DB).sql
