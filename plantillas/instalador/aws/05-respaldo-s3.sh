#!/usr/bin/env bash
# Opcional: copia de los respaldos de bd-NN en un bucket S3 privado, sin llaves y sin dar salida a Internet a la base (CP-6, CP-9, SC-28).
#   - Bucket privado, cifrado, versionado y solo por TLS; las copias se borran a los 90 días
#   - Endpoint de S3 tipo gateway (sin costo por hora) en la tabla de rutas privada: el tráfico no pasa por Internet
#   - Rol de la instancia con permiso solo para subir: desde bd-NN no se puede leer ni borrar lo ya copiado
# Uso: bash 05-respaldo-s3.sh crear | estado        (en CloudShell, después de 01-crear-infra.sh)
#   Si la cuenta no deja crear roles: PERFIL_INSTANCIA=LabInstanceProfile bash 05-respaldo-s3.sh crear
#   (en ese caso los permisos son los de ese perfil, no los mínimos de este script)
# Después, en bd-NN: sudo bash bd/06-copia-s3.sh s3://BUCKET
# Estado: script revisado y probado con una AWS CLI simulada. Aún NO se ha ejecutado en una cuenta real.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/../config.env"; source "$DIR/infra-$NN.env"
export AWS_DEFAULT_REGION=$REGION
CUENTA=$(aws sts get-caller-identity --query Account --output text)
BUCKET="plansec-$NN-respaldos-$CUENTA"
ROL="rol-bd-$NN-respaldos"

case "${1:-}" in
  crear)
    source "$DIR/s3-privado.sh"
    bucket_privado "$BUCKET"
    aws s3api put-bucket-lifecycle-configuration --bucket "$BUCKET" --lifecycle-configuration \
      '{"Rules":[{"ID":"vencer","Status":"Enabled","Filter":{"Prefix":""},"Expiration":{"Days":90},"NoncurrentVersionExpiration":{"NoncurrentDays":30}}]}'

    VPCE=$(aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VPC" "Name=service-name,Values=com.amazonaws.$REGION.s3" "Name=vpc-endpoint-state,Values=pending,available" --query 'VpcEndpoints[0].VpcEndpointId' --output text)
    if [[ -z $VPCE || $VPCE == None ]]; then
      VPCE=$(aws ec2 create-vpc-endpoint --vpc-id "$VPC" --vpc-endpoint-type Gateway --service-name "com.amazonaws.$REGION.s3" --route-table-ids "$RTPRIV" \
        --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":\"*\",\"Action\":\"s3:PutObject\",\"Resource\":\"arn:aws:s3:::$BUCKET/*\"}]}" \
        --tag-specifications "ResourceType=vpc-endpoint,Tags=[{Key=Name,Value=vpce-s3-$NN},{Key=Proyecto,Value=plansec-$NN}]" --query VpcEndpoint.VpcEndpointId --output text)
    fi

    PERFIL="${PERFIL_INSTANCIA:-$ROL}"
    if [[ -z "${PERFIL_INSTANCIA:-}" ]] && ! aws iam get-instance-profile --instance-profile-name "$ROL" >/dev/null 2>&1; then
      aws iam create-role --role-name "$ROL" --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
      aws iam put-role-policy --role-name "$ROL" --policy-name subir-respaldos --policy-document "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"s3:PutObject\",\"Resource\":\"arn:aws:s3:::$BUCKET/bd-$NN/*\"}]}"
      aws iam create-instance-profile --instance-profile-name "$ROL" >/dev/null
      aws iam add-role-to-instance-profile --instance-profile-name "$ROL" --role-name "$ROL"
      aws iam wait instance-profile-exists --instance-profile-name "$ROL"; sleep "${ESPERA_IAM:-10}"   # IAM tarda unos segundos en propagarse a EC2
    fi
    if [[ $(aws ec2 describe-iam-instance-profile-associations --filters "Name=instance-id,Values=$BD" "Name=state,Values=associating,associated" --query 'length(IamInstanceProfileAssociations)' --output text) == 0 ]]; then
      aws ec2 associate-iam-instance-profile --instance-id "$BD" --iam-instance-profile "Name=$PERFIL" >/dev/null
    fi
    echo "✅ Bucket s3://$BUCKET · endpoint $VPCE · perfil $PERFIL en $BD_HOST"
    echo "Siguiente, en $BD_HOST: sudo bash bd/06-copia-s3.sh s3://$BUCKET" ;;
  estado)
    echo "== Rutas de la subred privada (pl-… → vpce-…, sin 0.0.0.0/0)"
    aws ec2 describe-route-tables --route-table-ids "$RTPRIV" --query 'RouteTables[0].Routes[].[DestinationCidrBlock||DestinationPrefixListId,GatewayId]' --output table
    echo "== Acceso público bloqueado"; aws s3api get-public-access-block --bucket "$BUCKET" --output table
    echo "== Copias"; aws s3 ls "s3://$BUCKET/bd-$NN/" ;;
  *) echo "Uso: $0 crear|estado"; exit 1 ;;
esac
