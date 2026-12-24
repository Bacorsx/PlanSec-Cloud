#!/usr/bin/env bash
# Levanta la app generada con su base y TLS en una carpeta temporal y le corre probar-api.py.
# No toca el sistema: puertos altos en 127.0.0.1, sin systemd, sin /etc y sin contraseñas fijas. Al terminar borra todo.
# Usa los GRANT del instalador real, la configuración de Apache de la demo y sus datos ficticios.
# Uso: bash 60-app-local.sh [tema] [postgresql|mariadb]        (por defecto: ferreteria postgresql)
# EXPLORAR=1 bash 60-app-local.sh    deja la app abierta para usarla en el navegador, hasta Ctrl+C
# Requiere: python3, openssl, apache2 con PHP 8.3 (pdo_pgsql, pdo_mysql, mbstring) y PostgreSQL o MariaDB.
set -uo pipefail
TEMA="${1:-ferreteria}"; MOT="${2:-postgresql}"
G=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d /tmp/plansec-local.XXXXXX); PIDS=(); FALLAS=0
ok() { echo "  OK    $*"; }; mal() { echo "  FALLA $*"; FALLAS=$((FALLAS + 1)); }
N=(); [[ $EUID -eq 0 ]] && N=(runuser -u nobody --)
fin() { local rc=$?; trap - EXIT; for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done; wait 2>/dev/null; [[ -n ${CONSERVAR:-} ]] || rm -rf "$T"; exit $rc; }
trap fin EXIT
morir() { echo "$*"; tail -20 "$T"/*.log 2>/dev/null; exit 1; }

echo "== $TEMA · $MOT"
python3 "$G/generar.py" --codigo 07 --empresa "Empresa de prueba" --github prueba --tema "$TEMA" --motor "$MOT" --salida "$T" >/dev/null || exit 1
P=$T/plansec-07; I=$P/app-aws/instalador; source "$I/config.env"
cp "$G/demo/semilla.php" "$G/demo/apache.conf" "$T/"; mkdir "$T/cert" "$T/run"; export HOME=$T/run; cd "$T" || exit 1

openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=CA de prueba" -keyout ca.key -out ca.crt 2>/dev/null
for n in bd web; do
  openssl req -newkey rsa:2048 -nodes -subj "/CN=127.0.0.1" -keyout $n.key -out $n.csr 2>/dev/null
  openssl x509 -req -in $n.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 2 -out $n.crt -extfile <(echo "subjectAltName=IP:127.0.0.1") 2>/dev/null
done
mv web.* cert/; chmod 600 bd.key cert/web.key; [[ $EUID -eq 0 ]] && chown -R nobody "$T"; chmod 755 "$T"

CLAVE=$(openssl rand -hex 16); WEB_IP=127.0.0.1; PB=$((20000 + $$ % 20000)); PW=$((PB + 20000))   # puertos distintos: se pueden correr varias a la vez
expandir() { eval "cat <<SQL
$1
SQL"; }
if [[ $MOT == postgresql ]]; then
  B=$(ls -d /usr/lib/postgresql/*/bin | sort -V | tail -1)
  "${N[@]}" "$B/initdb" -D "$T/pg" -U postgres -A trust -E UTF8 --locale=C.UTF-8 >initdb.log 2>&1 || morir "initdb falló"
  printf 'local all postgres trust\nhostssl %s %s 127.0.0.1/32 scram-sha-256\nhost all all 0.0.0.0/0 reject\n' "$DB_NOMBRE" "$DB_USUARIO" | "${N[@]}" tee pg/pg_hba.conf >/dev/null
  "${N[@]}" "$B/postgres" -D "$T/pg" -p $PB -h 127.0.0.1 -k "$T/run" -c ssl=on -c ssl_cert_file="$T/bd.crt" -c ssl_key_file="$T/bd.key" >bd.log 2>&1 & PIDS+=($!)
  for _ in {1..50}; do "$B/pg_isready" -q -h "$T/run" -p $PB && break; sleep .2; done
  sql() { psql -X -q -v ON_ERROR_STOP=1 -h "$T/run" -p $PB -U postgres "$@"; }
  sql -c "CREATE ROLE $DB_USUARIO LOGIN PASSWORD '$CLAVE'" -c "CREATE DATABASE $DB_NOMBRE" && sql -d "$DB_NOMBRE" -f "$I/bd/esquema.sql" || morir "esquema"
  eval "$(grep '^TABLAS_APP=' "$I/bd/01-configurar-bd.sh")"
  expandir "$(sed -n '/^REVOKE ALL ON DATABASE/,/^SQL$/p' "$I/bd/01-configurar-bd.sh" | sed '$d')" | sql -d "$DB_NOMBRE" || morir "GRANT"
  consulta() { sql -tA -d "$DB_NOMBRE" -c "$1"; }
else
  "${N[@]}" mariadb-install-db --no-defaults --datadir="$T/my" --auth-root-authentication-method=normal --skip-test-db >initdb.log 2>&1 || morir "mariadb-install-db falló"
  "${N[@]}" mariadbd --no-defaults --datadir="$T/my" --socket="$T/run/my.sock" --pid-file="$T/run/my.pid" --port=$PB --bind-address=127.0.0.1 --skip-name-resolve \
    --ssl-ca="$T/ca.crt" --ssl-cert="$T/bd.crt" --ssl-key="$T/bd.key" --require-secure-transport=ON --tls-version=TLSv1.2,TLSv1.3 >bd.log 2>&1 & PIDS+=($!)
  sql() { mariadb --no-defaults -S "$T/run/my.sock" -u root "$@"; }
  for _ in {1..75}; do sql -e 'SELECT 1' >/dev/null 2>&1 && break; sleep .2; done
  sql -e "CREATE DATABASE $DB_NOMBRE CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci" && sql "$DB_NOMBRE" <"$I/bd/esquema.sql" || morir "esquema"
  expandir "$(grep -E '^(CREATE USER|GRANT) ' "$I/bd/01-configurar-bd.sh" | grep "'@'")" | sql || morir "GRANT"
  consulta() { sql -N "$DB_NOMBRE" -e "$1"; }
fi
[[ $(consulta "SELECT COUNT(*) FROM information_schema.table_privileges WHERE grantee LIKE '%$DB_USUARIO%' AND privilege_type IN ('DELETE','TRUNCATE','DROP')") == 0 ]] && ok "$DB_USUARIO no puede borrar" || mal "$DB_USUARIO tiene privilegios de borrado"

printf 'driver = %s\nhost = 127.0.0.1\nport = %s\ndbname = %s\nuser = %s\npassword = "%s"\nssl_ca = %s\n' "$DB_DRIVER" $PB "$DB_NOMBRE" "$DB_USUARIO" "$CLAVE" "$T/ca.crt" >db.ini
echo 'gestor_origen = "http://localhost:8080"' >app.ini
[[ $EUID -eq 0 ]] && chown nobody ./*.ini
export PLANSEC_PRIV=$P/app-aws/privado PLANSEC_DBINI=$T/db.ini PLANSEC_APPINI=$T/app.ini
export PUERTO=$PW RAIZ=$P/app-aws/publico CERT=$T/cert
"${N[@]}" env PLANSEC_CREDENCIALES="$T/run/credenciales" php semilla.php || morir "datos ficticios"
[[ $(stat -c %a run/credenciales) == 600 ]] && ok "credenciales al azar, en un archivo 600" || mal "permisos de credenciales"
for d in 'RewriteRule ^/api/v1(/.*)?$ /api-v1.php$1 [L,QSA]' 'SetEnvIf Authorization "(.+)" HTTP_AUTHORIZATION=$1'; do
  grep -qF "$d" apache.conf && grep -qF "$d" "$I/web/01-instalar-web.sh" && ok "demo e instalador comparten: ${d%% *}" || mal "demo e instalador difieren: $d"
done

M=/usr/lib/apache2/modules; PHPM=$(ls $M/libphp*.so | tail -1)
{ echo "ServerRoot $T"; echo "ServerName localhost"; echo "PidFile $T/run/apache.pid"; echo "ErrorLog $T/apache.log"; echo "Listen 127.0.0.1:$PUERTO"
  for m in mpm_prefork authz_core dir mime headers rewrite setenvif ssl; do echo "LoadModule ${m}_module $M/mod_$m.so"; done
  echo "LoadModule php_module $PHPM"; echo "Mutex file:$T/run"; echo "TypesConfig /etc/mime.types"
  echo '<FilesMatch "\.php$">'; echo 'SetHandler application/x-httpd-php'; echo '</FilesMatch>'; echo 'php_admin_value display_errors Off'; echo "php_admin_value session.save_path $T/run"
  [[ $EUID -eq 0 ]] && printf 'User nobody\nGroup nogroup\n'
  cat apache.conf; } >httpd.conf
# setsid: al detenerse, Apache envía SIGTERM a todo su grupo de procesos, que si no sería también el de este script
setsid /usr/sbin/apache2 -f "$T/httpd.conf" -DFOREGROUND >httpd.log 2>&1 & PIDS+=($!)
for _ in {1..40}; do curl -sk -o /dev/null https://127.0.0.1:$PUERTO/ && break; sleep .2; done
U=https://127.0.0.1:$PUERTO
[[ $(curl -s --cacert ca.crt -o /dev/null -w '%{http_code}' $U/) == 200 ]] && ok "página de ingreso por HTTPS" || morir "Apache no responde"

if [[ -n ${EXPLORAR:-} ]]; then   # para usarla a mano: queda abierta hasta Ctrl+C
  echo; echo "  $U/"; sed 's/^/  /' run/credenciales; while sleep 1; do :; done
fi

# ---- interfaz web: ingreso, token con vencimiento y límite por IP
J=$T/run/cj; read -r _ UA CA < <(grep ^ADMIN run/credenciales)
csrf() { grep -oP 'name="csrf" value="\K[^"]+' "$1" | head -1; }
curl -sk -c $J -b $J $U/ -o run/r.html
[[ $(curl -sk -c $J -b $J -o /dev/null -w '%{http_code}' --data-urlencode "csrf=$(csrf run/r.html)" -d accion=login -d "usuario=$UA" --data-urlencode "clave=$CA" $U/) == 303 ]] && ok "ingreso web del administrador" || mal "ingreso web"
for v in panel "${PADRE:-}" reportes auditoria usuarios padre hijo; do [[ -z $v ]] || { curl -sk -b $J "$U/?v=$v" -o run/v.html; grep -qiE 'fatal error|warning:|No fue posible' run/v.html && mal "vista $v"; }; done
curl -sk -b $J "$U/?v=usuarios" -o run/r.html
curl -skL -c $J -b $J --data-urlencode "csrf=$(csrf run/r.html)" -d accion=token_crear -d "nombre=Prueba web" -d dias=30 "$U/?v=usuarios" -o run/t.html
TK=$(grep -oE 'tg_[0-9a-f]{8}_[0-9a-f]{40}' run/t.html | head -1)
[[ -n $TK && $(curl -sk -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TK" $U/api/v1/kpis) == 200 ]] && ok "token de servicio creado en la web y aceptado por la API" || mal "token desde la web"
[[ $(consulta "SELECT COUNT(*) FROM tokens_gestor WHERE hash = '$(printf %s "${TK##*_}" | sha256sum | cut -d' ' -f1)'") == 1 ]] && ok "la base guarda solo el SHA-256 del token" || mal "hash del token"
consulta "UPDATE tokens_gestor SET expira_en = '2020-01-01 00:00:00' WHERE nombre = 'Prueba web'"
[[ $(curl -sk -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TK" $U/api/v1/kpis) == 401 ]] && ok "token vencido → 401" || mal "token vencido aceptado"

python3 "$G/pruebas/probar-api.py" $U/api/v1 --inseguro --credenciales run/credenciales || FALLAS=$((FALLAS + 1))

A=$(consulta "SELECT COUNT(*) FROM auditoria_app WHERE accion = 'api_token_invalido'")
[[ $A -ge 1 && $A -le 25 ]] && ok "más de 120 peticiones sin token dejan solo $A filas de auditoría" || mal "auditoría: $A filas de token_invalido"
rm -f $J; (( $(date +%-S) > 45 )) && sleep $((61 - $(date +%-S))); for i in {1..21}; do curl -sk -c $J -b $J $U/ -o run/r.html; C=$(curl -sk -c $J -b $J -o /dev/null -w '%{http_code}' --data-urlencode "csrf=$(csrf run/r.html)" -d accion=login -d usuario=nadie -d clave=x $U/); [[ $i == 1 ]] && C1=$C; done
[[ $C1 == 200 && $C == 429 ]] && ok "ingreso web: 429 al pasar de 20 por minuto" || mal "límite web: $C1 / $C"
if [[ $MOT == postgresql ]]; then
  PGPASSWORD=$CLAVE psql "host=127.0.0.1 port=$PB dbname=$DB_NOMBRE user=$DB_USUARIO sslmode=disable" -c 'SELECT 1' >/dev/null 2>&1 && mal "la base acepta conexiones sin TLS" || ok "la base rechaza conexiones sin TLS"
else
  mariadb --no-defaults --skip-ssl -h 127.0.0.1 -P $PB -u "$DB_USUARIO" -p"$CLAVE" -e 'SELECT 1' >/dev/null 2>&1 && mal "la base acepta conexiones sin TLS" || ok "la base rechaza conexiones sin TLS"
fi
grep -hE 'PHP (Warning|Notice|Fatal|Deprecated)|\[plansec\]' apache.log | head -5 | grep . && mal "avisos en el log de PHP" || ok "log de PHP limpio"
echo "FALLAS: $FALLAS ($TEMA · $MOT)"; ((FALLAS == 0))
