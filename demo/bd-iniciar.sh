#!/bin/bash
# Se ejecuta una sola vez, al crear la base: esquema, usuario de la app y los mismos GRANT del instalador de AWS.
set -euo pipefail
source /plansec/config.env
CLAVE=$(cat /secretos-bd/clave_app)
psql -v ON_ERROR_STOP=1 -U postgres -q <<SQL
CREATE ROLE $DB_USUARIO LOGIN PASSWORD '$CLAVE' NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE DATABASE $DB_NOMBRE;
SQL
psql -v ON_ERROR_STOP=1 -U postgres -q -d "$DB_NOMBRE" -f /plansec/bd/esquema.sql
eval "$(grep '^TABLAS_APP=' /plansec/bd/01-configurar-bd.sh)"
eval "cat <<SQL
$(sed -n '/^REVOKE ALL ON DATABASE/,/^SQL$/p' /plansec/bd/01-configurar-bd.sh | sed '$d')
SQL" | psql -v ON_ERROR_STOP=1 -U postgres -q -d "$DB_NOMBRE"
echo "Base $DB_NOMBRE lista: $DB_USUARIO sin DELETE y auditoria_app solo con SELECT e INSERT"
