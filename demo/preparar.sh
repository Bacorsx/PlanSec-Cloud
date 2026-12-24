#!/bin/bash
# Crea lo que en AWS hacen los instaladores: CA propia, certificados y contraseñas aleatorias. Nada viene fijo en la imagen.
# Cada servidor recibe un volumen con lo suyo: web no ve la llave privada de bd, ni bd la de web.
set -euo pipefail
B=/secretos-bd; W=/secretos-web
[[ -f $W/listo ]] && exit 0
cd "$(mktemp -d)"
openssl req -x509 -newkey rsa:3072 -nodes -days 90 -subj "/O=PlanSec demo/CN=CA de la demo" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" -keyout ca.key -out ca.crt 2>/dev/null
firmar() {   # nombre, subjectAltName
  openssl req -newkey rsa:2048 -nodes -subj "/O=PlanSec demo/CN=$1" -keyout "$1.key" -out "$1.csr" 2>/dev/null
  openssl x509 -req -in "$1.csr" -CA ca.crt -CAkey ca.key -CAcreateserial -days 90 -sha256 -out "$1.crt" \
    -extfile <(printf 'basicConstraints=CA:FALSE\nextendedKeyUsage=serverAuth\nsubjectAltName=%s\n' "$2") 2>/dev/null
}
firmar bd DNS:bd
firmar web DNS:localhost,IP:127.0.0.1
openssl rand -hex 24 > postgres; openssl rand -hex 24 > clave_app
install -m 640 -g 999 bd.crt bd.key postgres clave_app $B/          # 999 = grupo postgres de la imagen oficial
install -m 644 ca.crt web.crt $W/; install -m 600 web.key $W/
source /plansec/config.env
printf 'driver = pgsql\nhost = bd\nport = %s\ndbname = %s\nuser = %s\npassword = "%s"\nssl_ca = /secretos-web/ca.crt\n' \
  "$DB_PORT" "$DB_NOMBRE" "$DB_USUARIO" "$(cat clave_app)" > $W/db.ini
printf 'gestor_origen = "http://localhost:8080 http://127.0.0.1:8080"\n' > $W/app.ini
chown root:www-data $W/*.ini; chmod 640 $W/*.ini
touch $W/listo
echo "Certificados y contraseñas de la demo creados"
