#!/usr/bin/env bash
# Capturas automáticas para el gestor: ejecuta las secciones de evidencias.sh en ESTA instancia y
# entrega su salida real en JSON (host, fecha UTC, comando y sha256 de cada salida). El gestor dibuja cada salida
# como imagen y la pone en la fila de la bitácora o en la prueba que corresponde; el PDF las incluye solo.
# Uso (desde tu PC, la salida queda en tu PC y no en el servidor):
#   ssh web-{{NN}} "sudo bash ~/plansec-{{NN}}/app-aws/instalador/comun/capturas.sh" > capturas-web-{{NN}}.json
#   ssh bd-{{NN}}  "sudo bash ~/plansec-{{NN}}/app-aws/instalador/comun/capturas.sh" > capturas-bd-{{NN}}.json
# Luego, en el gestor: Implementación → «Importar capturas automáticas» (puedes elegir los dos archivos a la vez).
# No lee archivos de secretos (/root/.plansec-clave-app, frases LUKS, TOTP) y además oculta cualquier línea con
# password/secret/token/clave. Las secciones cuyo paso aún no se aplica salen con "listo": false y el gestor las omite.
set -uo pipefail
[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo" >&2; exit 1; }
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/../config.env"
H=$(hostname); TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
ES_BD=0; [[ $H == "$BD_HOST" ]] && ES_BD=1

# destino|ref o id de prueba|título|sección de evidencias.sh|condición para considerarla lista
ITEMS=(
  "bitacora|T09 / AC-2|Grupos, usuarios y áreas|identidad|getent group $G_ADMIN >/dev/null && [[ -d /srv/areas ]]"
  "bitacora|T09 / AC-6|sudo de desarrollo y auditoría|sudo|ls /etc/sudoers.d/*plansec* >/dev/null 2>&1"
  "bitacora|T09 / AC-17|SSH efectivo (sshd -T)|ssh|[[ -f /etc/ssh/sshd_config.d/10-plansec.conf ]]"
  "bitacora|T09 / IA-2(1)|MFA TOTP en PAM y sshd|mfa|grep -q google /etc/pam.d/sshd 2>/dev/null"
  "bitacora|T09 / SC-7|Firewall de host ($FIREWALL)|firewall|[[ $FIREWALL == ufw ]] && ufw status | grep -q active || nft list ruleset 2>/dev/null | grep -q 'policy drop'"
  "bitacora|T10 / AU-2|Reglas de auditd|auditd|auditctl -l 2>/dev/null | grep -q -- '-k '"
  "prueba|P5|SSH como root o con contraseña|root|true"
)
if (( ES_BD )); then ITEMS+=(
  "bitacora|T08 / AC-6|GRANTs del usuario de la app|grants|runuser -u postgres -- psql -lqt 2>/dev/null | grep -qw $DB_NOMBRE || mariadb -e 'select 1' >/dev/null 2>&1"
  "bitacora|T08 / SC-8|TLS obligatorio en la base de datos|tls|[[ -f /etc/plansec/tls/servidor.crt ]]"
  "prueba|P4|Salida a Internet desde bd-{{NN}}|salida|true"
  "bitacora|T11 / SC-28|Volumen cifrado LUKS|luks|[[ -f /etc/plansec-luks-dispositivo ]]"
  "bitacora|T11 / CP-9|Respaldo programado y archivos|respaldo|[[ -f /etc/cron.d/plansec-respaldo ]]"
); else ITEMS+=(
  "bitacora|T08 / SC-8|Canal TLS web → bd verificado|tls|[[ -f /etc/plansec/bd-ca.pem ]]"
); fi

i=0
for it in "${ITEMS[@]}"; do
  IFS='|' read -r destino ref titulo seccion cond <<<"$it"
  listo=false; bash -c "$cond" >/dev/null 2>&1 && listo=true
  salida=""; $listo && salida=$(timeout 60 bash "$DIR/evidencias.sh" "$seccion" 2>&1)
  printf '%s\n' "$destino" "$ref" "$titulo" "sudo bash comun/evidencias.sh $seccion" "$listo" > "$TMP/$i.meta"
  printf '%s' "$salida" > "$TMP/$i.out"; i=$((i + 1))
done

python3 - "$TMP" "$i" "$H" "$NN" <<'PY'
import hashlib, json, re, sys, datetime, os
tmp, n, host, nn = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
ansi = re.compile(r'\x1b\[[0-9;]*[A-Za-z]')
secreto = re.compile(r'(?i)\b(password|passwd|secret|token|clave|frase)\b(\s*[=:]\s*)\S+')
items = []
for k in range(n):
    destino, ref, titulo, comando, listo = open(os.path.join(tmp, f'{k}.meta'), encoding='utf-8').read().split('\n')[:5]
    salida = ansi.sub('', open(os.path.join(tmp, f'{k}.out'), encoding='utf-8', errors='replace').read())
    salida = '\n'.join('[línea con llave privada omitida]' if 'PRIVATE KEY' in l else secreto.sub(r'\1\2[oculto]', l) for l in salida.split('\n'))
    it = {'destino': destino, 'titulo': titulo, 'comando': comando, 'listo': listo == 'true',
          'salida': salida.strip('\n'), 'sha256': hashlib.sha256(salida.encode()).hexdigest()}
    it['id' if destino == 'prueba' else 'ref'] = ref
    items.append(it)
print(json.dumps({'tipo': 'capturas-plansec', 'version': 1, 'nn': nn, 'host': host,
                  'generado': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
                  'items': items}, ensure_ascii=False, indent=1))
PY
