#!/usr/bin/env bash
# Capturas automáticas de la consola AWS para el gestor. Se ejecuta en CloudShell (us-east-1) y solo LEE:
# describe-* y get-trail-status; no crea ni cambia nada. Busca los recursos por su etiqueta Name (VPC-NN, rt-privada-NN,
# web-NN, bd-NN…), así sirve aunque la infraestructura se haya creado a mano en la consola.
# Uso en CloudShell:
#   bash capturas-aws.sh > capturas-aws.json        → Acciones → Descargar archivo → capturas-aws.json
# Luego, en el gestor: Implementación → «Importar capturas automáticas».
set -uo pipefail
NN="${NN:-{{NN}}}"; export AWS_DEFAULT_REGION="${REGION:-us-east-1}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
id_de() { aws ec2 "describe-$1" --filters "Name=tag:Name,Values=$2" --query "$3" --output text 2>/dev/null | head -1; }
VPC=$(id_de vpcs "VPC-$NN" 'Vpcs[0].VpcId')
WEB=$(id_de instances "web-$NN" 'Reservations[].Instances[?State.Name!=`"terminated"`].InstanceId|[0]')
BD=$(id_de instances "bd-$NN" 'Reservations[].Instances[?State.Name!=`"terminated"`].InstanceId|[0]')
F="Name=vpc-id,Values=$VPC"; i=0
captura() {   # destino|ref|título|comandos (en un solo bash -c)
  IFS='|' read -r destino ref titulo cmd <<<"$1"
  { echo "═══ [aws $AWS_DEFAULT_REGION] $titulo — $(date -u '+%F %T') UTC"; bash -c "$cmd" 2>&1; } > "$TMP/$i.out"
  printf '%s\n' "$destino" "$ref" "$titulo" "$(echo "$cmd" | sed 's/  */ /g')" > "$TMP/$i.meta"; i=$((i + 1))
}
export VPC WEB BD F NN
[[ -n $VPC && $VPC != None ]] || { echo "No encontré la VPC con Name=VPC-$NN en $AWS_DEFAULT_REGION" >&2; exit 1; }

captura "bitacora|T04 / SC-7|VPC, subredes e instancias|aws ec2 describe-vpcs --vpc-ids \$VPC --query 'Vpcs[].[Tags[?Key==\`\"Name\"\`].Value|[0],VpcId,CidrBlock]' --output table; aws ec2 describe-subnets --filters \$F --query 'Subnets[].[Tags[?Key==\`\"Name\"\`].Value|[0],CidrBlock,AvailabilityZone,MapPublicIpOnLaunch]' --output table; aws ec2 describe-instances --filters \$F --query 'Reservations[].Instances[?State.Name!=\`\"terminated\"\`][].[Tags[?Key==\`\"Name\"\`].Value|[0],InstanceType,PrivateIpAddress,PublicIpAddress,State.Name,MetadataOptions.HttpTokens]' --output table"
captura "bitacora|T06 / SC-7|Tablas de rutas (rt-privada sin 0.0.0.0/0)|aws ec2 describe-route-tables --filters \$F --query 'RouteTables[].{Tabla:Tags[?Key==\`\"Name\"\`].Value|[0],Subredes:join(\`\",\"\`,Associations[].SubnetId||[\`\"-\"\`]),Rutas:join(\`\"  \"\`,Routes[].join(\`\"→\"\`,[DestinationCidrBlock||DestinationPrefixListId||\`\"?\"\`,GatewayId||NatGatewayId||\`\"?\"\`,State]))}' --output table; echo; echo 'NAT Gateways activos en la VPC:'; aws ec2 describe-nat-gateways --filter \$F 'Name=state,Values=pending,available' --query 'NatGateways[].[NatGatewayId,State,Tags[?Key==\`\"Name\"\`].Value|[0]]' --output table | grep . || echo '  (ninguno)'"
captura "bitacora|T05 / SC-7|Reglas de entrada de ambos Security Groups|for g in sg-web-\$NN sg-bd-\$NN; do echo \"== \$g\"; aws ec2 describe-security-groups --filters \$F Name=group-name,Values=\$g --query 'SecurityGroups[0].IpPermissions[].[IpProtocol,FromPort,ToPort,join(\`\",\"\`,IpRanges[].CidrIp),join(\`\",\"\`,UserIdGroupPairs[].GroupId)]' --output table; done"
captura "bitacora|HZ-01 / AU-2, AU-9, AU-11|CloudTrail: trail y estado de registro|aws cloudtrail describe-trails --query 'trailList[].[Name,S3BucketName,IsMultiRegionTrail,LogFileValidationEnabled]' --output table; for t in \$(aws cloudtrail describe-trails --query 'trailList[].Name' --output text); do echo \"== get-trail-status \$t\"; aws cloudtrail get-trail-status --name \$t --query '{IsLogging:IsLogging,UltimaEntrega:LatestDeliveryTime,UltimaValidacion:LatestDigestDeliveryTime}' --output table; done"
captura "bitacora|T12 / CP-9|Snapshots de los volúmenes|for v in \$(aws ec2 describe-volumes --filters Name=attachment.instance-id,Values=\$WEB,\$BD --query 'Volumes[].VolumeId' --output text); do aws ec2 describe-snapshots --owner-ids self --filters Name=volume-id,Values=\$v --query 'Snapshots[].[SnapshotId,VolumeId,VolumeSize,StartTime,State,Encrypted]' --output text; done | sort -k4 | column -t | sed '1i SnapshotId VolumeId GiB Inicio Estado Cifrado' | grep . ; true"

python3 - "$TMP" "$i" "$NN" <<'PY'
import hashlib, json, os, sys, datetime
tmp, n, nn = sys.argv[1], int(sys.argv[2]), sys.argv[3]
items = []
for k in range(n):
    destino, ref, titulo, comando = open(os.path.join(tmp, f'{k}.meta'), encoding='utf-8').read().split('\n')[:4]
    salida = open(os.path.join(tmp, f'{k}.out'), encoding='utf-8', errors='replace').read().strip('\n')
    vacia = len([l for l in salida.split('\n')[1:] if l.strip()]) == 0
    items.append({'destino': destino, 'ref': ref, 'titulo': titulo, 'comando': comando, 'listo': not vacia,
                  'salida': salida, 'sha256': hashlib.sha256(salida.encode()).hexdigest()})
print(json.dumps({'tipo': 'capturas-plansec', 'version': 1, 'nn': nn, 'host': 'aws-cloudshell',
                  'generado': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
                  'items': items}, ensure_ascii=False, indent=1))
PY
