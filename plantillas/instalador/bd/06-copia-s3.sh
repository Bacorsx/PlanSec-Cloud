#!/usr/bin/env bash
# Opcional: después de cada respaldo diario, sube a S3 el archivo más reciente y su SHA-256 con el rol de la instancia (sin llaves).
# Requiere aws/05-respaldo-s3.sh y AWS CLI v2 en bd-NN (instálala mientras exista la NAT temporal: sudo snap install aws-cli --classic).
# Uso: sudo bash 06-copia-s3.sh s3://BUCKET
# Estado: NO desplegado en una cuenta real todavía.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/../config.env"
[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo"; exit 1; }
DESTINO="${1:?Uso: $0 s3://BUCKET}"
[[ $DESTINO =~ ^s3://[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$ ]] || { echo "Destino no válido: $DESTINO"; exit 1; }
[[ -x /usr/local/sbin/respaldo-plansec.sh ]] || { echo "Primero ejecuta 03-respaldo-cron.sh"; exit 1; }
AWS=$(command -v aws || true); [[ -n $AWS ]] || { echo "Falta AWS CLI v2"; exit 1; }

cat > /usr/local/sbin/copia-s3-plansec.sh <<EOF
#!/usr/bin/env bash
set -uo pipefail
ARCH=\$(ls -t /respaldos/${DB_NOMBRE}_*.sql.gz 2>/dev/null | head -1)
[[ -n "\$ARCH" ]] || { logger -t copia-s3-plansec "ERROR: no hay respaldos que copiar"; exit 1; }
for f in "\$ARCH" "\$ARCH.sha256"; do
  $AWS s3 cp "\$f" "$DESTINO/bd-$NN/" --region $REGION --sse AES256 --only-show-errors || { logger -t copia-s3-plansec "ERROR: no se copió \$f"; exit 1; }
done
logger -t copia-s3-plansec "OK \$ARCH → $DESTINO/bd-$NN/"
EOF
chmod 750 /usr/local/sbin/copia-s3-plansec.sh
echo "$CRON_RESPALDO root /usr/local/sbin/respaldo-plansec.sh && /usr/local/sbin/copia-s3-plansec.sh" > /etc/cron.d/plansec-respaldo
chmod 644 /etc/cron.d/plansec-respaldo
/usr/local/sbin/copia-s3-plansec.sh && journalctl -t copia-s3-plansec --no-pager | tail -2
echo "✅ Copia a $DESTINO/bd-$NN/ después de cada respaldo"
