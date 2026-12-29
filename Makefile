DB = d.viktorova
PSQL = psql -X -U postgres -v ON_ERROR_STOP=1

.PHONY: db check dump

db:
	$(PSQL) -d postgres -f $(DB).sql

check:
	$(PSQL) -P pager=off -d $(DB) $(addprefix -f ,$(sort $(wildcard queries/*.sql)))

dump:
	printf '%s\n' 'drop database if exists "$(DB)";' \
		"create database \"$(DB)\" template template0 encoding 'UTF8' locale 'C';" \
		'\connect "$(DB)"' > $(DB).sql.tmp
	sed '/^alter table/,$$d' db/schema.sql >> $(DB).sql.tmp
	$(PSQL) -qAt -d $(DB) -f db/export.sql >> $(DB).sql.tmp
	sed -n '/^alter table/,$$p' db/schema.sql >> $(DB).sql.tmp
	mv $(DB).sql.tmp $(DB).sql
