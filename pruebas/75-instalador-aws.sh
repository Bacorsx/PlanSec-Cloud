#!/usr/bin/env bash
# Ejecuta los scripts de instalador/aws con una AWS CLI simulada: no se conecta a ninguna cuenta.
# Comprueba las llamadas que harían (cifrado, IMDSv2, bucket privado, permisos mínimos) y que repetirlos no duplique recursos.
# No reemplaza una ejecución real: la CLI simulada acepta cualquier parámetro.
set -uo pipefail
G=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; F=0
ok() { echo "  OK    $*"; }; mal() { echo "  FALLA $*"; F=$((F + 1)); }
hay() { grep -qF -- "$2" "$T/llamadas" && ok "$1" || mal "$1"; }; nohay() { grep -qE -- "$2" "$T/llamadas" && mal "$1" || ok "$1"; }
python3 "$G/generar.py" --codigo 07 --empresa "Empresa de prueba" --github prueba --salida "$T" >/dev/null || exit 1
mkdir "$T/bin"; export LLAMADAS=$T/llamadas PATH=$T/bin:$PATH ESPERA_IAM=0
cat > "$T/bin/aws" <<'AWS'
#!/usr/bin/env python3
import os, re, sys, json
a = sys.argv[1:]
with open(os.environ["LLAMADAS"], "a") as f: f.write(" ".join(a).replace("\n", " ") + "\n")
for i, x in enumerate(a):   # todo documento JSON en línea debe ser válido
    if a[i - 1] in ("--policy", "--policy-document", "--assume-role-policy-document", "--block-device-mappings", "--lifecycle-configuration", "--server-side-encryption-configuration"):
        json.loads(x)
op, n = " ".join(a[:2]), os.environ.get("EXISTE") == "1"
if op in ("s3api head-bucket", "iam get-instance-profile") and not n: sys.exit(254)
if op == "sts get-caller-identity": print("123456789012")
elif op in ("cloudtrail describe-trails", "ec2 describe-iam-instance-profile-associations"): print(int(n))
elif op == "ec2 describe-vpc-endpoints": print("vpce-1" if n else "None")
elif op == "ec2 describe-addresses": print("203.0.113.7")
elif op == "ec2 describe-instances" and "Tags" in " ".join(a): print("web-07")
elif re.match("ec2 (create|run|allocate|import|describe)", op): print({"create-key-pair": "LLAVE-SIMULADA"}.get(a[1], a[1].split("-", 1)[-1] + "-sim"))
AWS
chmod +x "$T/bin/aws"; cd "$T/plansec-07/app-aws/instalador/aws" || exit 1

echo "== 01-crear-infra.sh"; : > "$LLAMADAS"
bash 01-crear-infra.sh 203.0.113.9 >"$T/01.log" 2>&1 && ok "termina" || { mal "termina con error"; tail -5 "$T/01.log"; }
grep -c '^ec2 run-instances' "$LLAMADAS" | grep -qx 2 && ok "dos instancias" || mal "número de instancias"
[[ $(grep '^ec2 run-instances' "$LLAMADAS" | grep -c 'HttpTokens=required') == 2 ]] && ok "IMDSv2 obligatorio en ambas" || mal "IMDSv2"
[[ $(grep '^ec2 run-instances' "$LLAMADAS" | grep -o '"Encrypted":true' | wc -l) == 3 ]] && ok "los tres discos cifrados" || mal "discos sin cifrar"
nohay "ni 22 ni la base abiertos a Internet" '(FromPort=(22|5432|3306)|--port (22|5432|3306)).*0\.0\.0\.0/0'
[[ -s infra-07.env ]] || mal "sin infra-07.env"

echo "== 04-cloudtrail.sh"; : > "$LLAMADAS"
bash 04-cloudtrail.sh crear >"$T/04.log" 2>&1 && ok "termina" || { mal "termina con error"; tail -5 "$T/04.log"; }
hay "trail en todas las regiones con validación" "--is-multi-region-trail --enable-log-file-validation"; hay "empieza a registrar" "cloudtrail start-logging"
hay "bucket sin acceso público" "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
: > "$LLAMADAS"; EXISTE=1 bash 04-cloudtrail.sh crear >/dev/null 2>&1; nohay "repetirlo no crea otro trail ni otro bucket" 'create-(trail|bucket)'

echo "== 05-respaldo-s3.sh"; : > "$LLAMADAS"
bash 05-respaldo-s3.sh crear >"$T/05.log" 2>&1 && ok "termina" || { mal "termina con error"; tail -5 "$T/05.log"; }
hay "bucket cifrado" '"SSEAlgorithm":"AES256"'; hay "bucket versionado" "Status=Enabled"; hay "solo TLS" '"aws:SecureTransport":"false"'
hay "endpoint tipo gateway" "--vpc-endpoint-type Gateway"; grep 'put-role-policy' "$LLAMADAS" | grep -q '"Action":"s3:PutObject"' && ok "el rol solo puede subir" || mal "permisos del rol"
nohay "sin llaves de acceso" 'create-access-key'
: > "$LLAMADAS"; EXISTE=1 bash 05-respaldo-s3.sh crear >/dev/null 2>&1; nohay "repetirlo no duplica recursos" 'create-(bucket|role|vpc-endpoint|instance-profile)|associate-iam'
: > "$LLAMADAS"; PERFIL_INSTANCIA=LabInstanceProfile bash 05-respaldo-s3.sh crear >/dev/null 2>&1; nohay "con un perfil existente no toca IAM" '^iam '

echo "== capturas-aws.sh"
bash capturas-aws.sh 2>"$T/c.log" | python3 -c "import json,sys; d=json.load(sys.stdin); assert d['tipo']=='capturas-plansec' and d['nn']=='07' and d['items']" && ok "JSON válido para el gestor" || { mal "capturas"; tail -3 "$T/c.log"; }
grep -E '^(ec2|cloudtrail|iam|s3api) ' "$LLAMADAS" >/dev/null; : > "$LLAMADAS"; bash capturas-aws.sh >/dev/null 2>&1; nohay "solo lee" '^[a-z0-9]+ (create|delete|put|run|modify|start|stop)'
echo "FALLAS: $F"; ((F == 0))
