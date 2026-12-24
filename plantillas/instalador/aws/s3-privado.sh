#!/usr/bin/env bash
# Función compartida por 04-cloudtrail.sh y 05-respaldo-s3.sh (se carga con source, no se ejecuta sola).
# bucket_privado NOMBRE [SENTENCIAS]: crea el bucket si no existe y lo deja privado, cifrado, versionado y solo por TLS.
# SENTENCIAS: objetos JSON extra para la política, separados por coma.
bucket_privado() {
  local b="$1" extra="${2:-}"
  if ! aws s3api head-bucket --bucket "$b" 2>/dev/null; then
    if [[ $REGION == us-east-1 ]]; then aws s3api create-bucket --bucket "$b" >/dev/null
    else aws s3api create-bucket --bucket "$b" --create-bucket-configuration "LocationConstraint=$REGION" >/dev/null; fi
  fi
  aws s3api put-public-access-block --bucket "$b" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  aws s3api put-bucket-encryption --bucket "$b" --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
  aws s3api put-bucket-versioning --bucket "$b" --versioning-configuration Status=Enabled
  aws s3api put-bucket-policy --bucket "$b" --policy "{\"Version\":\"2012-10-17\",\"Statement\":[
{\"Sid\":\"SoloTLS\",\"Effect\":\"Deny\",\"Principal\":\"*\",\"Action\":\"s3:*\",\"Resource\":[\"arn:aws:s3:::$b\",\"arn:aws:s3:::$b/*\"],\"Condition\":{\"Bool\":{\"aws:SecureTransport\":\"false\"}}}${extra:+,$extra}]}"
}
