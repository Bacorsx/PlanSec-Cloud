#!/usr/bin/env bash
# Registro de la cuenta AWS: crea un trail de CloudTrail en todas las regiones, con su bucket S3 privado (AU-2, AU-6, AU-9, AU-12).
# Sin un trail, AWS conserva solo 90 días de eventos de administración.
# Uso: bash 04-cloudtrail.sh crear | estado
# Costo: la primera copia de los eventos de administración en un trail no se cobra; S3 cobra por lo almacenado.
# Estado: script revisado y probado con una AWS CLI simulada. Aún NO se ha ejecutado en una cuenta real.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/../config.env"
export AWS_DEFAULT_REGION=$REGION
TRAIL="trail-plansec-$NN"
CUENTA=$(aws sts get-caller-identity --query Account --output text)
BUCKET="plansec-$NN-cloudtrail-$CUENTA"

case "${1:-}" in
  crear)
    source "$DIR/s3-privado.sh"
    ARN="arn:aws:cloudtrail:$REGION:$CUENTA:trail/$TRAIL"
    bucket_privado "$BUCKET" "$(cat <<EOF
{"Sid":"TrailLeeAcl","Effect":"Allow","Principal":{"Service":"cloudtrail.amazonaws.com"},"Action":"s3:GetBucketAcl","Resource":"arn:aws:s3:::$BUCKET","Condition":{"StringEquals":{"aws:SourceArn":"$ARN"}}},
{"Sid":"TrailEscribe","Effect":"Allow","Principal":{"Service":"cloudtrail.amazonaws.com"},"Action":"s3:PutObject","Resource":"arn:aws:s3:::$BUCKET/AWSLogs/$CUENTA/*","Condition":{"StringEquals":{"s3:x-amz-acl":"bucket-owner-full-control","aws:SourceArn":"$ARN"}}}
EOF
)"
    if [[ $(aws cloudtrail describe-trails --trail-name-list "$TRAIL" --query 'length(trailList)' --output text) == 0 ]]; then
      aws cloudtrail create-trail --name "$TRAIL" --s3-bucket-name "$BUCKET" --is-multi-region-trail --enable-log-file-validation >/dev/null
    fi
    aws cloudtrail start-logging --name "$TRAIL"
    echo "✅ $TRAIL registra en s3://$BUCKET. Evidencia:"; bash "$0" estado ;;
  estado)
    aws cloudtrail describe-trails --trail-name-list "$TRAIL" --query 'trailList[].[Name,S3BucketName,IsMultiRegionTrail,LogFileValidationEnabled]' --output table
    aws cloudtrail get-trail-status --name "$TRAIL" --query '[IsLogging,LatestDeliveryTime,LatestDigestDeliveryTime]' --output table ;;
  *) echo "Uso: $0 crear|estado"; exit 1 ;;
esac
