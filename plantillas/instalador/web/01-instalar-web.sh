#!/usr/bin/env bash
# Despliega en web-NN la aplicación del negocio (app-aws). El gestor es OTRA aplicación (Cloudflare Pages) que la lee por
# /api/v1 con un token de solo lectura; aquí solo se define desde qué origen puede leerla (/etc/plansec/app.ini).
#  - Webroot (/var/www/html): solo index.php, api.php, api-v1.php, app.js y estilo.css
#  - Lógica y configuración fuera del webroot (/var/www/plansec); credenciales en /etc/plansec/db.ini (640 root:www-data)
#  - Conexión a bd-NN por TLS verificando el certificado con la CA del proyecto (SC-8); HTTPS con redirección desde HTTP
#  - Crea el primer usuario administrador de la aplicación
# Uso: sudo bash 01-instalar-web.sh
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/../config.env"
APP="$(cd "$DIR/../.." && pwd)"   # carpeta app-aws/ del repositorio plansec-NN (este script está en app-aws/instalador/web)
[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo"; exit 1; }
paso() { echo -e "\n\033[1;34m▶ $*\033[0m"; }
PRIV=/var/www/plansec

paso "Credenciales y CA de la base de datos (fuera del código)"
install -d -m 750 -o root -g www-data /etc/plansec
if [[ ! -s /etc/plansec/bd-ca.pem ]]; then
  read -rp "Pega la línea de la CA (en bd-$NN: sudo cat /root/.plansec-ca-bd.b64): " CAB64
  echo "$CAB64" | base64 -d > /etc/plansec/bd-ca.pem 2>/dev/null || true
  openssl x509 -in /etc/plansec/bd-ca.pem -noout 2>/dev/null || { rm -f /etc/plansec/bd-ca.pem; echo "La CA pegada no es un certificado válido."; exit 1; }
fi
chmod 644 /etc/plansec/bd-ca.pem
openssl x509 -in /etc/plansec/bd-ca.pem -noout -subject -enddate | sed 's/^/  CA: /'
if [[ ! -s /etc/plansec/db.ini ]] || ! grep -q '^ssl_ca' /etc/plansec/db.ini; then
  read -rsp "Pega la contraseña de $DB_USUARIO (en bd-$NN: sudo cat /root/.plansec-clave-app): " CLAVE; echo
  [[ $CLAVE =~ ^[A-Za-z0-9]+$ ]] || { echo "Contraseña con formato inesperado."; exit 1; }
  cat > /etc/plansec/db.ini <<EOF
driver = $DB_DRIVER
host = $BD_IP
port = $DB_PORT
dbname = $DB_NOMBRE
user = $DB_USUARIO
password = "$CLAVE"
ssl_ca = /etc/plansec/bd-ca.pem
EOF
fi
chown root:www-data /etc/plansec/db.ini; chmod 640 /etc/plansec/db.ini
ls -l /etc/plansec/

paso "Apache + PHP endurecidos"
a2enmod ssl headers rewrite >/dev/null
cat > /etc/apache2/conf-available/plansec-seguridad.conf <<'EOF'
ServerTokens Prod
ServerSignature Off
TraceEnable Off
Header always set X-Content-Type-Options "nosniff"
Header always set X-Frame-Options "DENY"
Header always set Referrer-Policy "no-referrer"
<DirectoryMatch "/\.git">
    Require all denied
</DirectoryMatch>
<Directory /var/www/plansec>
    Require all denied
</Directory>
EOF
a2enconf plansec-seguridad >/dev/null
PHPINI=$(php -r 'echo php_ini_loaded_file();' | sed 's/cli/apache2/')
sed -i 's/^expose_php.*/expose_php = Off/; s/^display_errors.*/display_errors = Off/; s/^;\?session.cookie_httponly.*/session.cookie_httponly = 1/; s/^;\?session.use_strict_mode.*/session.use_strict_mode = 1/' "$PHPINI"

paso "HTTPS (certificado autofirmado CN=$WEB_HOST) y redirección HTTP → HTTPS"
if [[ ! -f /etc/ssl/private/plansec.key ]]; then
  openssl req -x509 -nodes -newkey rsa:2048 -days 365 -subj "/CN=$WEB_HOST/O=PlanSec-$NN" \
    -addext "basicConstraints=critical,CA:FALSE" -addext "subjectAltName=DNS:$WEB_HOST,DNS:localhost" \
    -keyout /etc/ssl/private/plansec.key -out /etc/ssl/certs/plansec.crt 2>/dev/null
  chmod 600 /etc/ssl/private/plansec.key
fi
sed -i 's#SSLCertificateFile.*#SSLCertificateFile /etc/ssl/certs/plansec.crt#; s#SSLCertificateKeyFile.*#SSLCertificateKeyFile /etc/ssl/private/plansec.key#' /etc/apache2/sites-available/default-ssl.conf
a2ensite default-ssl >/dev/null
if ! grep -q 'PlanSec redireccion' /etc/apache2/sites-available/000-default.conf; then
  sed -i '/<VirtualHost \*:80>/a\    # PlanSec redireccion a HTTPS (SC-8)\n    RewriteEngine On\n    RewriteCond %{HTTPS} off\n    RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [R=301,L]' /etc/apache2/sites-available/000-default.conf
fi

paso "Publicar la app en / (lógica en $PRIV)"
rm -rf /var/www/html/index.html /var/www/html/api-gestor.php /var/www/html/config_tema.php /var/www/html/estilo.css.bak /var/www/html/gestion
install -d -m 750 -o root -g www-data $PRIV
install -m 640 -o root -g www-data "$APP"/privado/*.php $PRIV/
install -m 644 "$APP"/publico/* /var/www/html/

paso "API REST: /api/v1/... → api-v1.php y cabecera Authorization hacia PHP"
sed -i '/# PlanSec api v1/,/# PlanSec api fin/d' /etc/apache2/sites-available/default-ssl.conf
sed -i '/<VirtualHost .*:443>/a\    # PlanSec api v1\n    RewriteEngine On\n    RewriteRule ^/api/v1(/.*)?$ /api-v1.php$1 [L,QSA]\n    SetEnvIf Authorization "(.+)" HTTP_AUTHORIZATION=$1\n    # PlanSec api fin' /etc/apache2/sites-available/default-ssl.conf

paso "Acceso del gestor (otra aplicación): orígenes que pueden llamar a /api/v1"
GESTOR_ORIGEN="${GESTOR_ORIGEN:-https://plansec-$NN.pages.dev}"
printf '; Orígenes (separados por espacio) desde los que el gestor puede llamar a /api/v1 (CORS)\ngestor_origen = "%s"\n' "$GESTOR_ORIGEN" > /etc/plansec/app.ini
chown root:www-data /etc/plansec/app.ini; chmod 640 /etc/plansec/app.ini
echo "  gestor_origen = $GESTOR_ORIGEN   (otro origen: GESTOR_ORIGEN=\"https://… http://localhost:8080\" sudo -E bash $0)"
chown -R root:www-data /var/www/html; find /var/www/html -type d -exec chmod 755 {} +
apache2ctl configtest && systemctl restart apache2

paso "Prueba de conexión web → BD con TLS verificado (P3 / P9)"
runuser -u www-data -- php -r '
require "/var/www/plansec/nucleo.php";
try { $c = canal_bd(); if (!$c["ok"]) throw new Exception("sin conexión");
  echo "Conexión OK como " . ini()["user"] . " desde " . gethostname() . " · " . ($c["tls"] ?: "SIN TLS") . " · " . $c["cipher"] . " · certificado verificado: " . ($c["verificado"] ? "sí" : "no") . "\n";
  if (!$c["tls"]) exit(1);
} catch (Throwable $e) { echo "FALLO: revisa el log de PHP (/var/log/apache2/error.log)\n"; exit(1); }'

paso "Primer usuario administrador de la aplicación"
if [[ $(runuser -u www-data -- php -r 'require "/var/www/plansec/nucleo.php"; echo valor("SELECT COUNT(*) FROM usuarios_app WHERE rol = ?", ["admin"]);') == 0 ]]; then
  read -rp "Usuario administrador de la app [admin$NN]: " UAPP; UAPP=${UAPP:-admin$NN}
  while :; do
    read -rsp "Contraseña (mín. 12, letras y números): " C1; echo
    read -rsp "Repite la contraseña: " C2; echo
    [[ "$C1" == "$C2" ]] || { echo "No coinciden."; continue; }
    printf '%s' "$C1" | runuser -u www-data -- php $PRIV/crear-usuario.php "$UAPP" admin "Administrador $NN" && break
  done
  unset C1 C2
else
  echo "  Ya existe un administrador de la app."
fi
curl -sk -o /dev/null -w "HTTPS local: %{http_code}\n" https://localhost/
curl -sk -o /dev/null -w "API salud:   %{http_code} (debe ser 200)\n" https://localhost/api/v1/salud
curl -s -o /dev/null -w "HTTP local:  %{http_code} (debe ser 301 → HTTPS)\n" http://localhost/
echo -e "\n✅ App publicada: https://<IP_ELASTICA_WEB>/  ·  crea usuarios y el token del gestor en Usuarios (rol administrador)"
